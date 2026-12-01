#!/bin/bash
# Clone the student's own PintOS Lab2 repository from the campus Gitea.
# Idempotent: does nothing once ~/pintos is already a git checkout.
set -euo pipefail

GITEA_BASE="${GITEA_BASE:-http://10.15.29.22:3000}"
LAB_REPO="${LAB_REPO:-pintos-project3}"
TARGET="${HOME}/pintos"

if [ -d "$TARGET/.git" ]; then
    echo "已初始化：$TARGET"
    git -C "$TARGET" remote -v | sed 's/^/  /'
    exit 0
fi

user="${STUDENT_ID:-}"
if [ -z "$user" ]; then
    read -r -p "Gitea 用户名（学号/登录名）: " user
fi
if [ -z "$user" ]; then
    echo "错误：未提供 Gitea 用户名" >&2
    exit 1
fi

# Never merge into a directory that is not a git checkout; keep it as a backup.
if [ -e "$TARGET" ]; then
    backup="${TARGET}.orig.$(date +%Y%m%d%H%M%S)"
    mv "$TARGET" "$backup"
    echo "检测到非 git 的 $TARGET，已移动到 $backup"
fi

url="${GITEA_BASE%/}/$user/$LAB_REPO.git"
clone_url="$url"

# Optional token path for non-interactive provisioning / CI smoke tests.
if [ -n "${GITEA_TOKEN:-}" ]; then
    case "$GITEA_BASE" in
        http://*)  clone_url="http://$user:${GITEA_TOKEN}@${GITEA_BASE#http://}" ;;
        https://*) clone_url="https://$user:${GITEA_TOKEN}@${GITEA_BASE#https://}" ;;
    esac
    clone_url="${clone_url%/}/$user/$LAB_REPO.git"
fi

# Credentials typed once are kept in ~/.git-credentials inside the student's volume.
git config --global credential.helper store
git config --global pull.rebase true
git config --global init.defaultBranch main

echo "从 $url 克隆..."
if ! git clone "$clone_url" "$TARGET"; then
    echo >&2
    echo "克隆失败，请依次检查：" >&2
    echo "  1. 用户名 $user 是否正确；" >&2
    echo "  2. 是否已在 $GITEA_BASE/cs130-26fa/$LAB_REPO 点击 Use this template 创建自己的仓库；" >&2
    echo "  3. Gitea 密码 / 访问令牌是否正确。" >&2
    exit 1
fi

cd "$TARGET"
# Drop a token embedded in the clone URL; keep only the clean repository URL.
git remote set-url origin "$url"
git config user.name "$user"
git config user.email "$user@shanghaitech.edu.cn"

echo
echo "完成：$TARGET（分支 $(git branch --show-current)）"
echo "下一步：cd ~/pintos && make -C src/userprog"
