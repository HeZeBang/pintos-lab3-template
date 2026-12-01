# PintOS Lab3: Virtual Memory

本仓库是操作系统课程 Project 3 的学生仓库，基于 PintOS。
推送后会自动运行 public tests（Gitea Actions），结果见仓库的 Actions 页面；
TA 侧的 hidden 用例与最终成绩由私有判分仓给出。

初始骨架尚未实现虚拟内存，而且**不包含 Lab2 的 userprog 实现**，public tests 会大量失败，这是预期的。

---

## 0. 初始化（第一次进入虚拟机）

Gitea 内网地址：<http://10.15.29.22:3000>

```bash
lab-setup
```

它会把

```
http://10.15.29.22:3000/<你的用户名>/pintos-project3.git
```

clone 到 `~/pintos`，并配置好 git 身份、`pull.rebase` 和凭据保存。
仓库还没有的话，先在 <http://10.15.29.22:3000/cs130-26fa/pintos-project3> 点 **Use this template**。

手动方式：

```bash
cd ~
git clone http://10.15.29.22:3000/<你的用户名>/pintos-project3.git pintos
cd pintos
git config user.name  "<你的用户名>"
git config user.email "<你的用户名>@shanghaitech.edu.cn"
git config pull.rebase true
git config credential.helper store
```

> 只有一份仓库、一份历史。不要 `git init` 新仓库，不要拉官方 PintOS 仓库，
> 不要让 `origin` 指向别人的仓库。虚拟机不参与判分，Gitea 仓库才参与。

---

## 1. 先并入 Lab2 的实现

Project 3 依赖 Lab2 的参数传递与系统调用。开始 VM 之前，把 Lab2 的代码合进来：

```bash
# 先在另一个目录 clone 你的 project2 仓库
cd ~
git clone http://10.15.29.22:3000/<你的用户名>/pintos-project2.git pintos2

# 把 Lab2 的实现覆盖到 project3
cp -a ~/pintos2/src/userprog/. ~/pintos/src/userprog/
cp -a ~/pintos2/src/threads/.  ~/pintos/src/threads/
# 如果你改过 lib/ 或 devices/，也一并复制对应文件
```

然后：

```bash
cd ~/pintos
git add -A
git commit -m "merge lab2 userprog implementation"
git push
```

此时 `tests/userprog` 和 `tests/filesys/base` 应该开始通过；`tests/vm` 仍然全红，属于正常。

---

## 2. 实验内容

在现有内核上实现虚拟内存：

| 任务 | 内容 |
|------|------|
| Task 1 | 页表与 supplemental page table（SPT） |
| Task 2 | Frame table 与页面替换（clock / LRU） |
| Task 3 | 缺页处理与栈增长 |
| Task 4 | 内存映射文件 `mmap` / `munmap` |
| Task 5 | 用户内存访问的安全性（跨页、非法指针） |

完整要求见
[Stanford CS140 Project 3](https://web.stanford.edu/class/cs140/projects/pintos/pintos_4.html)。

本仓库的 `src/vm/` 目前只有 `Make.vars` / `Makefile`。你新增的源文件需要写进
`src/Makefile.build`，把这一行替换成实际文件列表：

```make
#vm_SRC = vm/file.c        # Some file.
vm_SRC  = vm/page.c
vm_SRC += vm/frame.c
vm_SRC += vm/swap.c
```

---

## 3. 编译与测试

```bash
cd ~/pintos/src/vm
make

# 全部 public 用例：userprog 66 + vm 34 + filesys/base 13 = 113
make check
```

单独跑某个用例：

```bash
cd ~/pintos/src/vm
make check TESTS=tests/vm/page-linear
```

VM 测试较重，`make check` 可能需要几分钟；CI 里给每个用例的超时是 240 秒。

---

## 4. 提交与 CI

```bash
cd ~/pintos
git status
git add -A
git commit -m "lab3: ..."
git push
```

每次 push 会跑 113 个 public tests。注意：

- 只提交源码，不要提交 `build/`、`*.o`、`*.d`；
- public tests 全绿不等于满分，hidden 用例覆盖更多边界；
- 正式判分从 Gitea 仓库拉代码。

提交前：

```bash
git remote -v        # 应指向 http://10.15.29.22:3000/<你>/pintos-project3.git
git status           # 没有未提交修改
git log --oneline -3
```

---

## 5. 常见问题

**大量 userprog 测试失败**
还没有并入 Lab2 的 userprog 实现，见第 1 节。

**`vm/page.c: No such file`**
`Makefile.build` 里的 `vm_SRC` 指向了还没创建的文件；先创建文件或保持注释状态。

**push 被拒绝 / unrelated histories**
说明在错误的历史里操作。确认 `origin` 只指向自己的仓库；必要时
`mv ~/pintos ~/pintos.broken && lab-setup`，再把改动拷回。

**测试超时**
VM 测试在慢机器上可能接近超时；本地可先用
`make check TESTS=tests/vm/page-linear SIMULATOR=--qemu` 单独定位。

---

## 6. 调试

```bash
cd ~/pintos/src/vm/build
pintos --gdb -v -k -T 240 --bochs -- -q run page-linear

# 另一个终端
pintos-gdb kernel.o
(gdb) target remote localhost:1234
(gdb) b page_fault
```

---

## 7. 参考

- [Stanford PintOS Project 3](https://web.stanford.edu/class/cs140/projects/pintos/pintos_4.html)
- [PintOS 参考手册](https://web.stanford.edu/class/cs140/projects/pintos/pintos.pdf)
- `doc/vm.tmpl`（设计文档模板），提交时复制为 `src/vm/DESIGNDOC`
