#!/usr/bin/env bash
# ============================================================================
#  测试机连通性体检（Tailscale 优先）
#
#  用法: bash /d/project/DE/.git-cleanup/lab-connect-check.sh
#
#  背景
#    测试机有两套地址：
#      - lab-test      走 Tailscale（MagicDNS），【任何网络可用】← 主路径
#      - lab-test-lan  走局域网直连 192.168.1.121，仅同网段有效 ← 备用
#    所以判据以 tailnet 为主；两个都试，能通一个就算好。
#
#  ⚠️ 测试机防火墙拦 ICMP 但放行 TCP 22 → ping 不通不代表连不上。
#     测试机默认 shell 是 cmd，多命令要用 & 而非 ; 。
# ============================================================================
set -u

LAB=lab-test
LAB_LAN=lab-test-lan
TS='/c/Program Files/Tailscale/tailscale.exe'

echo '=== 0) 本机网络位置 ==='
ipconfig 2>/dev/null | grep -a 'IPv4' | sed 's/^/  /'

echo
echo '=== 1) Tailscale 隧道状态 ==='
if [ -x "$TS" ]; then
  "$TS" status 2>/dev/null | sed 's/^/  /'
else
  echo '  ⚠️ 本机未装 Tailscale 客户端'
fi

echo
echo '=== 2) SSH via tailnet（主判据）==='
out_ts=$(timeout 40 ssh -o BatchMode=yes -o ConnectTimeout=15 "$LAB" "hostname" 2>&1 \
         | grep -v 'post-quantum\|store now\|openssh.com/pq\|may need to be upgraded\|^\s*\*\*')
if echo "$out_ts" | grep -qi 'DESKTOP-QIGSGG1'; then
  echo "  ✅ $out_ts"
else
  echo '  ❌ 不通：'
  echo "$out_ts" | tail -2 | sed 's/^/     /'
fi

echo
echo '=== 3) SSH via LAN（备用，仅同网段有效）==='
out_lan=$(timeout 25 ssh -o BatchMode=yes -o ConnectTimeout=8 "$LAB_LAN" "hostname" 2>&1 \
          | grep -v 'post-quantum\|store now\|openssh.com/pq\|may need to be upgraded\|^\s*\*\*')
if echo "$out_lan" | grep -qi 'DESKTOP-QIGSGG1'; then
  echo "  ✅ $out_lan（同网段，延迟更低）"
else
  echo '  — 不通（不在同一网段时属正常）'
fi

echo
echo '=== 4) Tailscale 点对点延迟 ==='
if [ -x "$TS" ]; then
  "$TS" ping --c 3 "$LAB" 2>&1 | sed 's/^/  /'
fi

echo
echo '=== 结论 ==='
if echo "$out_ts" | grep -qi 'DESKTOP-QIGSGG1' || echo "$out_lan" | grep -qi 'DESKTOP-QIGSGG1'; then
  echo '  ✅ 可以连上测试机，正常干活'
  echo '     （建议统一用 ssh lab-test，它在任何网络下都有效）'
else
  echo '  ❌ 连不上。排查顺序：'
  echo '     1) 本机 Tailscale 是否登录/在线:  tailscale status'
  echo '     2) 测试机 Tailscale 是否在线:     从 Tailscale 后台看 machines'
  echo '     3) 测试机是否睡眠/关机（Tailscale 也会掉线）'
fi
