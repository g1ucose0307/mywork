#!/usr/bin/env bash
# ============================================================================
#  把 .gitignore 排除的大体积资料同步到实验室测试机
#
#  为什么需要这个：这些目录被 .gitignore 排除（体积大 / 厂商原始资料），
#  git 带不过去，所以在测试机上要单独同步一次。
#
#  ⚠️ 关键坑：远端必须用 Git 自带的 GNU tar。
#     Windows 自带的 C:\Windows\System32\tar.exe 是 bsdtar，会把中文目录名
#     按 GBK 解释 → 解出 `杞<E219>欢璧勬枡` 这种乱码目录，.gitignore 也就匹配不上。
#
#  用法: bash /d/project/DE/.git-cleanup/sync-materials.sh
# ============================================================================
set -u

LAB=lab-test
REMOTE_TAR='C:\Program Files\Git\usr\bin\tar.exe'
REPO=/d/project/DE
DEST='D:/DE'

DIRS=(
  'document/软件资料/原厂资料'
  'testexplorer/TestExplorermoog'
  'document/present'
)

# 可选：只同步指定目录，例如
#   bash sync-materials.sh document/present
# 不传参数则同步全部。用于补同步单个目录时，不必重传几百 MB 的原厂资料。
if [ $# -gt 0 ]; then
  DIRS=("$@")
fi

echo '=== 0) 测试机可达性 ==='
# 走 Tailscale（ssh lab-test 在 ~/.ssh/config 里指向 tailnet MagicDNS），任何网络可用
if ! timeout 40 ssh -o BatchMode=yes -o ConnectTimeout=15 "$LAB" "hostname" 2>/dev/null | grep -qi 'DESKTOP-QIGSGG1'; then
  echo '  测试机不可达（ssh lab-test 失败）—— 请确认它已开机且 Tailscale 在线'
  exit 1
fi
echo '  ✓ 可达（经 Tailscale）'

for d in "${DIRS[@]}"; do
  echo
  echo "=== 同步 $d ==="
  if [ ! -d "$REPO/$d" ]; then
    echo "  本地不存在，跳过"
    continue
  fi
  lf=$(find "$REPO/$d" -type f | wc -l)
  lb=$(find "$REPO/$d" -type f -printf '%s\n' | awk '{s+=$1} END{print s}')
  echo "  本地: $lf 个文件 / $lb 字节"

  # document/present 是"部分入库"的：md 与 docx 在 git 里，其余（示意图 PNG、
  # zip、校核 json）不入库。所以只同步未入库的类型 —— 用 tar 覆盖跟踪文件会让
  # 工作区行尾与 git 期望不一致，测试机上 git status 就永远不干净。
  ex=()
  case "$d" in
    document/present) ex=(--exclude='*.md' --exclude='*.docx') ;;
  esac

  start=$(date +%s)
  tar cf - ${ex[@]+"${ex[@]}"} -C "$REPO" "$d" 2>/dev/null \
    | ssh -o BatchMode=yes "$LAB" "\"$REMOTE_TAR\" xf - -C $DEST" 2>/dev/null
  ec=$?
  echo "  传输 exit=$ec  用时 $(( $(date +%s) - start )) 秒"

  if [ $ec -ne 0 ]; then
    echo "  !! 传输失败，请重跑本脚本（tar 会覆盖同名文件）"
    exit 1
  fi
done

echo
echo '=== 完成 ==='
echo '  验证建议（在测试机上跑，避免中文路径编码问题）：'
echo '    D:\DE 里 git status 应为 0 changes'
echo '    （原厂资料 / TestExplorermoog / present 里未入库的部分都在 .gitignore 里，
      正确落位后不会出现在 status 中）'
