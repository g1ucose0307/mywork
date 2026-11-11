#!/usr/bin/env bash
# hack_setup 清理：把 4 个孤本与派生物搬到 main 仓库的规范位置
set -u

S='C:/Users/yyy/orca/workspaces/DE/hack_setup'
DST_BIN='/d/project/DE/document/软件资料/原厂资料/SmarTEST_2022R1.2_原始二进制'
DST_GEN='/d/project/DE/document/~生成物/hack_setup'

echo '=== 第 1 步：4 个孤本 → 原厂资料/SmarTEST_2022R1.2_原始二进制/ ==='
mkdir -p "$DST_BIN"
for f in ntsim_sbc.exe smartest.exe TestExplorer.exe SmarTESTDataServer.exe; do
  src="$S/\$dst/$f"
  cp -p "$src" "$DST_BIN/$f"
  a=$(stat -c %s "$src")
  b=$(stat -c %s "$DST_BIN/$f" 2>/dev/null)
  if [ "$a" = "$b" ]; then
    printf '  OK   %-28s %s B\n' "$f" "$b"
  else
    printf '  FAIL %-28s 源=%s 目标=%s\n' "$f" "$a" "$b"
  fi
done

echo
echo '=== 第 2 步：派生物 → ~生成物/hack_setup/ ==='
mkdir -p "$DST_GEN"
for d in extracted ida_out _doc_render; do
  cp -rp "$S/$d" "$DST_GEN/"
  a=$(find "$S/$d" -type f | wc -l);  b=$(find "$DST_GEN/$d" -type f | wc -l)
  sa=$(find "$S/$d" -type f -printf '%s\n' | awk '{s+=$1} END{print s}')
  sb=$(find "$DST_GEN/$d" -type f -printf '%s\n' | awk '{s+=$1} END{print s}')
  if [ "$a" = "$b" ] && [ "$sa" = "$sb" ]; then
    printf '  OK   %-16s %s 个文件 / %s B\n' "$d" "$b" "$sb"
  else
    printf '  FAIL %-16s 源 %s/%s  目标 %s/%s\n' "$d" "$a" "$sa" "$b" "$sb"
  fi
done
cp -p "$S/nsis_block0.bin" "$DST_GEN/"
a=$(stat -c %s "$S/nsis_block0.bin"); b=$(stat -c %s "$DST_GEN/nsis_block0.bin")
[ "$a" = "$b" ] && printf '  OK   %-16s %s B\n' nsis_block0.bin "$b" || printf '  FAIL %-16s %s vs %s\n' nsis_block0.bin "$a" "$b"

echo
echo '=== 校验目标位置 ==='
printf '  %-58s %s\n' "$DST_BIN" "$(du -sh "$DST_BIN" | cut -f1)"
printf '  %-58s %s\n' "$DST_GEN" "$(du -sh "$DST_GEN" | cut -f1)"
echo
echo '  确认被 gitignore（不应污染 git 状态）:'
for p in "$DST_BIN" "$DST_GEN"; do
  rel=${p#/d/project/DE/}
  printf '    %-52s ' "$rel"
  git -C /d/project/DE check-ignore -q "$rel" && echo '已忽略 ✅' || echo '未忽略 ❗'
done
echo
echo '=== main 工作区状态（应仍是 0 条改动）==='
echo "  $(git -C /d/project/DE status --porcelain | wc -l) 条"
