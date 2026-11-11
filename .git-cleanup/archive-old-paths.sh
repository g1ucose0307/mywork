#!/usr/bin/env bash
# 把 11 个"已从工作区删除但仍在 HEAD 里"的文件归档到 document/~历史/ 下
# 做法：git checkout HEAD -- 恢复 → git mv 到归档位（git 会识别为重命名，不丢内容）
set -u
cd /d/project/DE

ARCH="document/~历史"

# old<TAB>new
MAP=$(cat <<'EOF'
document/SmarTEST重构技术方案初版.md	document/~历史/早期方案/SmarTEST重构技术方案初版.md
document/SmarTEST重构技术方案评审意见.md	document/~历史/早期方案/SmarTEST重构技术方案评审意见.md
document/SmarTEST重构项目工时与成本估算.md	document/~历史/早期方案/SmarTEST重构项目工时与成本估算.md
document/待确认事项.md	document/~历史/早期方案/待确认事项.md
document/C++反编译代码在SmartBAR重构中的作用与局限技术说明.md	document/~历史/早期方案/C++反编译代码在SmartBAR重构中的作用与局限技术说明.md
document/.qa_technical_solution/SmarTEST重构技术方案初版_V0.1.docx	document/~历史/qa_technical_solution/SmarTEST重构技术方案初版_V0.1.docx
document/.qa_technical_solution/architecture.png	document/~历史/qa_technical_solution/architecture.png
document/.qa_technical_solution/control_flow.png	document/~历史/qa_technical_solution/control_flow.png
document/.qa_technical_solution/build_docx.py	document/~历史/qa_technical_solution/build_docx.py
document/用户手册/Test Software User Manual.docx	document/~历史/用户手册/Test Software User Manual.docx
document/用户手册/TestSoftware机翻使用手册.pdf	document/~历史/用户手册/TestSoftware机翻使用手册.pdf
EOF
)

echo '=== 1) 从 HEAD 恢复到原路径 ==='
while IFS=$'\t' read -r old new; do
  [ -z "$old" ] && continue
  git checkout "HEAD" -- "$old" && echo "  restored  $old"
done <<< "$MAP"

echo
echo '=== 2) 建归档目录 ==='
mkdir -p "$ARCH/早期方案" "$ARCH/qa_technical_solution" "$ARCH/用户手册"
echo "  $ARCH/{早期方案,qa_technical_solution,用户手册}"

echo
echo '=== 3) git mv 到归档位 ==='
while IFS=$'\t' read -r old new; do
  [ -z "$old" ] && continue
  git mv "$old" "$new" && echo "  moved  $old"
done <<< "$MAP"

echo
echo '=== 4) 结果 ==='
git status --short | head -30
echo
echo '  未暂存残留（应为空）:'
git status --porcelain | grep -v '^R ' | grep -v '^A ' | sed 's/^/    /' || true
