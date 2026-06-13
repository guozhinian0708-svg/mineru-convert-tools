#!/bin/bash
# ============================================================
# doc2md 启动器 — 双击此文件即可运行
# 支持拖拽 Word 文件到终端窗口
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MAIN_SCRIPT="${SCRIPT_DIR}/doc2md.sh"

clear
echo "╔══════════════════════════════════════════════╗"
echo "║      Word → Markdown 转换工具               ║"
echo "║      .docx / .doc  →  .md                  ║"
echo "║      powered by MinerU                      ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

# 检查主脚本是否存在
if [[ ! -f "$MAIN_SCRIPT" ]]; then
    echo "[错误] 找不到 doc2md.sh，请确保启动文件与 doc2md.sh 在同一目录。"
    echo "按任意键退出..."
    read -r
    exit 1
fi

# 提示用户输入
echo "请将 Word 文件（.doc 或 .docx）拖拽到此处，或手动输入文件路径："
echo ""
read -r -p "文件路径: " INPUT_PATH
echo ""

# 去除拖拽时可能产生的首尾空格和引号
INPUT_PATH=$(echo "$INPUT_PATH" | sed "s/^[[:space:]]*//;s/[[:space:]]*$//;s/^['\"]//;s/['\"]$//")

# 去除 macOS 拖拽时可能加的反斜杠转义空格
INPUT_PATH=$(echo "$INPUT_PATH" | sed 's/\\//g')

if [[ -z "$INPUT_PATH" ]]; then
    echo "[错误] 未输入文件路径。"
    echo "按任意键退出..."
    read -r
    exit 1
fi

if [[ ! -f "$INPUT_PATH" ]]; then
    echo "[错误] 文件不存在: $INPUT_PATH"
    echo "按任意键退出..."
    read -r
    exit 1
fi

echo "----------------------------------------------"
echo "正在转换，请耐心等待..."
echo ""

# 调用主脚本
"$MAIN_SCRIPT" "$INPUT_PATH"

EXIT_CODE=$?

echo ""
echo "----------------------------------------------"
if [[ $EXIT_CODE -eq 0 ]]; then
    echo "✅ 转换成功！输出目录: ${SCRIPT_DIR}/output/"
else
    echo "❌ 转换过程中出现错误（退出码: $EXIT_CODE），请查看上方日志。"
fi
echo ""
echo "按任意键关闭此窗口..."
read -r
