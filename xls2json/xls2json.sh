#!/bin/bash
# ============================================================
# xls2json.sh — Excel 转 JSON 脚本（基于 MinerU）
# ============================================================
# 用法:
#   ./xls2json.sh <Excel文件路径>
#
# 示例:
#   ./xls2json.sh ~/Documents/数据.xlsx
#   ./xls2json.sh ~/Documents/旧表.xls
# ============================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_BASE_DIR="${SCRIPT_DIR}/output"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
log_info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }
log_step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

usage() {
    sed -n '2,12p' "$0" | sed 's/^# \?//'
    exit 1
}

INPUT_FILE="${1:-}"
if [[ -z "$INPUT_FILE" || "$INPUT_FILE" == "-h" || "$INPUT_FILE" == "--help" ]]; then
    usage
fi

if [[ ! -f "$INPUT_FILE" ]]; then
    log_error "文件不存在: $INPUT_FILE"
    exit 1
fi

INPUT_FILE_ABS="$(cd "$(dirname "$INPUT_FILE")" 2>/dev/null && pwd)/$(basename "$INPUT_FILE")" || INPUT_FILE_ABS="$INPUT_FILE"
FILE_EXT=$(echo "${INPUT_FILE##*.}" | tr '[:upper:]' '[:lower:]')

if [[ "$FILE_EXT" != "xls" && "$FILE_EXT" != "xlsx" ]]; then
    log_error "不支持的文件类型: .${FILE_EXT}（仅支持 .xls 和 .xlsx）"
    exit 1
fi

if ! command -v mineru-open-api &> /dev/null; then
    log_error "未找到 mineru-open-api，请安装: npm install -g mineru-open-api"
    exit 1
fi

DOC_NAME="$(basename "$INPUT_FILE" | sed 's/\.[^.]*$//')"
SAFE_NAME=$(echo "$DOC_NAME" | sed 's/[^a-zA-Z0-9_\-一-鿿]/-/g' | sed 's/-\{2,\}/-/g' | sed 's/^-//' | head -c 80)
[[ -z "$SAFE_NAME" ]] && SAFE_NAME="xls-$(date +%Y%m%d-%H%M%S)"

OUTPUT_DIR="${OUTPUT_BASE_DIR}/${SAFE_NAME}"
[[ -d "$OUTPUT_DIR" ]] && OUTPUT_DIR="${OUTPUT_DIR}_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTPUT_DIR"

echo ""
echo "=========================================="
echo "  Excel → JSON 转换（MinerU）"
echo "=========================================="
log_info "输入文件: ${INPUT_FILE_ABS}"
log_info "文件类型: .${FILE_EXT}"
log_info "输出目录: ${OUTPUT_DIR}"
echo "------------------------------------------"

if [[ "$FILE_EXT" == "xlsx" ]]; then
    # .xlsx: 使用 flash-extract 先转 md，再标注
    log_step "使用 flash-extract 模式"
    log_info "正在转换..."
    mineru-open-api flash-extract "$INPUT_FILE_ABS" -o "$OUTPUT_DIR"
else
    # .xls: 使用 extract + json 输出
    log_step "使用 extract 模式（输出 JSON）"
    log_info "正在转换..."
    mineru-open-api extract "$INPUT_FILE_ABS" -o "$OUTPUT_DIR" -f json
fi

echo ""
log_info "✅ 转换完成！"
echo ""

# 列出输出
if find "$OUTPUT_DIR" -type f 2>/dev/null | read -r; then
    find "$OUTPUT_DIR" -type f | sort | while read -r f; do
        echo "  📄 $f"
    done
else
    log_warn "未找到输出文件，请查看: ${OUTPUT_DIR}"
fi
echo ""
