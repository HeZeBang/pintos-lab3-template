# syntax=docker/dockerfile:1
FROM syrriinge/pintos-sp24:latest

# SSH + git only. The image intentionally contains no PintOS source and no .git:
# every student clones their own Gitea repository at first login.
RUN apt-get update \
  && apt-get install -y --no-install-recommends openssh-server git ca-certificates \
  && rm -rf /var/lib/apt/lists/*

# Change root's home directory to /home/student (persisted by the platform volume)
RUN mkdir -p /home/student \
  && usermod -d /home/student root \
  && cp -a /root/. /home/student/ 2>/dev/null || true

ENV HOME=/home/student

# Configure SSH
RUN mkdir -p /var/run/sshd \
  && sed -i 's/#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config \
  && sed -i 's/#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
  && sed -i 's/#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config \
  && (sed -i 's/UsePAM.*/UsePAM no/' /etc/ssh/sshd_config || echo "UsePAM no" >> /etc/ssh/sshd_config) \
  && echo "root:root" | chpasswd

# One-command bootstrap: clone the student's own Gitea repository.
COPY lab-setup.sh /usr/local/bin/lab-setup
RUN chmod +x /usr/local/bin/lab-setup

# Login environment. /etc/profile.d is not shadowed by the /home/student volume.
RUN printf '%s\n' \
    'export GITEA_BASE="${GITEA_BASE:-http://10.15.29.22:3000}"' \
    'export LAB_REPO="${LAB_REPO:-pintos-project3}"' \
    'export PATH="$PATH:$HOME/pintos/src/utils"' \
    'export GDBMACROS="$HOME/pintos/src/misc/gdb-macros"' \
    'if [ -t 1 ] && [ ! -d "$HOME/pintos/.git" ]; then' \
    '  echo "[lab] 尚未初始化：运行 lab-setup 从 Gitea 克隆你的实验仓库。"' \
    'fi' \
    > /etc/profile.d/00-lab.sh

# --- Seed files on the rootfs (never shadowed by the student volume) ---
RUN mkdir -p /opt/lab-seed
COPY README.md /opt/lab-seed/README.md
RUN printf '%s\n' \
    'export GITEA_BASE="${GITEA_BASE:-http://10.15.29.22:3000}"' \
    'export LAB_REPO="${LAB_REPO:-pintos-project3}"' \
    'export PATH="$PATH:$HOME/pintos/src/utils"' \
    'export GDBMACROS="$HOME/pintos/src/misc/gdb-macros"' \
    '[ -f /etc/profile.d/00-lab.sh ] && . /etc/profile.d/00-lab.sh' \
    > /opt/lab-seed/.bashrc

# --- Seed script: copy seed -> /home/student once per persistent volume ---
RUN printf '%s\n' \
    '#!/bin/sh' \
    'set -e' \
    'mkdir -p /home/student' \
    'if [ ! -f /home/student/.seeded ]; then' \
    '    echo "Seeding /home/student from /opt/lab-seed (first boot)..."' \
    '    cp -a /opt/lab-seed/. /home/student/' \
    '    date -u +%%FT%%TZ > /home/student/.seeded' \
    'fi' \
    > /usr/local/bin/seed-home.sh \
  && chmod +x /usr/local/bin/seed-home.sh

# --- Startup: seed first, then sshd ---
RUN printf '#!/bin/bash\nset -e\n/usr/local/bin/seed-home.sh\nif [ ! -f /etc/ssh/ssh_host_rsa_key ]; then\n    ssh-keygen -A\nfi\n/usr/sbin/sshd -t\nexec /usr/sbin/sshd -D -e\n' > /start.sh \
  && chmod +x /start.sh

WORKDIR /home/student

EXPOSE 22

CMD ["/start.sh"]
