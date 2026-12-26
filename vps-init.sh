#!/usr/bin/env bash
# vps-init.sh：新开的 Vultr VPS（Ubuntu / Debian）第一次登录后跑一遍的初始化脚本
#
# 做 5 件事：更新软件包、时区改成北京时间、加 Swap（内存 2 GB 及以下才加）、开启 BBR、用 ufw 只放行 SSH/80/443。
# 不建用户、不改 SSH 配置、不装面板，跑完服务器还是原来的登录方式。
#
# 用法（root 登录后）：
#   bash vps-init.sh --check   只检查，列出现状和会做什么，不改任何东西
#   bash vps-init.sh           先列出会做什么，输入 y 才执行
#   bash vps-init.sh -y        不问，直接执行
set -euo pipefail

MODE=ask
case "${1:-}" in
  --check) MODE=check ;;
  -y|--yes) MODE=yes ;;
  "") ;;
  -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
  *) echo "不认识的参数：$1（可用：--check、-y）"; exit 1 ;;
esac

[ "$(id -u)" -eq 0 ] || { echo "请用 root 运行（或在命令前加 sudo）"; exit 1; }
[ -f /etc/os-release ] && . /etc/os-release || { echo "认不出系统"; exit 1; }
case "${ID:-}" in ubuntu|debian) ;; *) echo "这个脚本只支持 Ubuntu 和 Debian，当前是 ${PRETTY_NAME:-未知}"; exit 1 ;; esac

TZ_WANT=Asia/Shanghai
MEM_MB=$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo)
SWAP_MB=$(awk '/SwapTotal/ {printf "%d", $2/1024}' /proc/meminfo)
SWAP_WANT=$(( MEM_MB <= 1024 ? 1024 : 2048 ))
SSH_PORT=$(sshd -T 2>/dev/null | awk '/^port / {print $2; exit}' || true); SSH_PORT=${SSH_PORT:-22}
line() { printf '%s\n' "------------------------------------------------------------"; }

echo "== 现状 =="
echo "系统：${PRETTY_NAME}，内核 $(uname -r)"
echo "CPU：$(nproc) 核，内存：${MEM_MB} MB，Swap：${SWAP_MB} MB，硬盘：$(df -h / | awk 'NR==2 {print $2 " 共，已用 " $3}')"
echo "时区：$(timedatectl show -p Timezone --value 2>/dev/null || cat /etc/timezone)"
echo "TCP 拥塞控制：$(sysctl -n net.ipv4.tcp_congestion_control)（可用：$(sysctl -n net.ipv4.tcp_available_congestion_control)）"
if command -v ufw >/dev/null; then echo "防火墙 ufw：$(ufw status | head -1 | sed 's/Status: //')"; else echo "防火墙 ufw：没装"; fi
echo "SSH 端口：${SSH_PORT}"
UPG=$(apt-get -s upgrade 2>/dev/null | grep -c '^Inst ' || true)
echo "可更新的软件包：${UPG} 个（按本机缓存的软件源列表算）"
line

TODO=()
TODO+=("更新软件包（apt-get update && upgrade）")
[ "$(timedatectl show -p Timezone --value 2>/dev/null)" = "$TZ_WANT" ] || TODO+=("时区改成 ${TZ_WANT}（北京时间）")
if [ "$SWAP_MB" -eq 0 ] && [ "$MEM_MB" -le 2048 ]; then TODO+=("加 ${SWAP_WANT} MB Swap（/swapfile）"); fi
[ "$(sysctl -n net.ipv4.tcp_congestion_control)" = bbr ] || TODO+=("开启 BBR（写 /etc/sysctl.d/99-bbr.conf）")
TODO+=("ufw 只放行 SSH(${SSH_PORT})、80、443 并启用")
echo "== 会做的事 =="
for i in "${!TODO[@]}"; do echo "  $((i+1)). ${TODO[$i]}"; done
line
[ "$MODE" = check ] && { echo "只检查模式，没有改动。去掉 --check 再运行就会执行上面几步。"; exit 0; }
if [ "$MODE" = ask ]; then read -r -p "执行上面 ${#TODO[@]} 步？[y/N] " a; [ "$a" = y ] || [ "$a" = Y ] || { echo "没有执行。"; exit 0; }; fi

T0=$(date +%s)
step() { echo; echo "[$1] $2"; }
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a
step 1 "更新软件包"
apt-get update -qq
apt-get -y -qq -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold upgrade >/dev/null
echo "    完成，还可更新：$(apt-get -s upgrade 2>/dev/null | grep -c '^Inst ' || true) 个"
step 2 "时区"
timedatectl set-timezone "$TZ_WANT"; echo "    现在是 $(date '+%Y-%m-%d %H:%M %Z')"
step 3 "Swap"
if [ "$SWAP_MB" -eq 0 ] && [ "$MEM_MB" -le 2048 ]; then
  fallocate -l "${SWAP_WANT}M" /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count="$SWAP_WANT" status=none
  chmod 600 /swapfile; mkswap /swapfile >/dev/null; swapon /swapfile
  grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
  echo 'vm.swappiness=10' > /etc/sysctl.d/99-swappiness.conf; sysctl -q -p /etc/sysctl.d/99-swappiness.conf
  echo "    已加 ${SWAP_WANT} MB，swappiness=10"
else echo "    跳过（已有 ${SWAP_MB} MB Swap 或内存大于 2 GB）"; fi
step 4 "BBR"
printf 'net.core.default_qdisc=fq\nnet.ipv4.tcp_congestion_control=bbr\n' > /etc/sysctl.d/99-bbr.conf
sysctl -q -p /etc/sysctl.d/99-bbr.conf
echo "    拥塞控制：$(sysctl -n net.ipv4.tcp_congestion_control)，队列：$(sysctl -n net.core.default_qdisc)"
step 5 "防火墙 ufw"
command -v ufw >/dev/null || apt-get -y -qq install ufw >/dev/null
ufw allow "${SSH_PORT}/tcp" >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
ufw --force enable >/dev/null
ufw status | sed -n '1p;/ALLOW/p' | sed 's/^/    /'
line
echo "全部完成，用时 $(( $(date +%s) - T0 )) 秒。内存 ${MEM_MB} MB，Swap $(awk '/SwapTotal/ {printf "%d", $2/1024}' /proc/meminfo) MB。"
[ -f /var/run/reboot-required ] && echo "系统提示需要重启（内核有更新）：方便时运行 reboot。" || true
