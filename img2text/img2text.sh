#!/bin/bash
# ============================================================
# img2text.sh — 图片 OCR 文字提取脚本（基于 MinerU）
# ============================================================
# 用法:
#   ./img2text.sh <图片文件路径>
#
# 支持格式: png, jpg, jpeg, jp2, webp, gif, bmp
#
# 示例:
#   ./img2text.sh ~/Pictures/截图.png
#   ./img2text.sh ~/Pictures/扫描件.jpg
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
    sed -n '2,14p' "$0" | sed 's/^# \?//'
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

# 支持的图片格式
SUPPORTED="png|jpg|jpeg|jp2|webp|gif|bmp"
if ! echo "$FILE_EXT" | grep -qE "^($SUPPORTED)$"; then
    log_error "不支持的图片格式: .${FILE_EXT}"
    log_info "支持: png, jpg, jpeg, jp2, webp, gif, bmp"
    exit 1
fi

if ! command -v mineru-open-api &> /dev/null; then
    log_error "未找到 mineru-open-api，请安装: npm install -g mineru-open-api"
    exit 1
fi

DOC_NAME="$(basename "$INPUT_FILE" | sed 's/\.[^.]*$//')"
SAFE_NAME=$(echo "$DOC_NAME" | sed 's/[^a-zA-Z0-9_\-一-鿿]/-/g' | sed 's/-\{2,\}/-/g' | sed 's/^-//' | head -c 80)
[[ -z "$SAFE_NAME" ]] && SAFE_NAME="img-$(date +%Y%m%d-%H%M%S)"

OUTPUT_DIR="${OUTPUT_BASE_DIR}/${SAFE_NAME}"
[[ -d "$OUTPUT_DIR" ]] && OUTPUT_DIR="${OUTPUT_DIR}_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTPUT_DIR"

echo ""
echo "=========================================="
echo "  图片 → 文字提取（MinerU OCR）"
echo "=========================================="
log_info "输入文件: ${INPUT_FILE_ABS}"
log_info "文件格式: .${FILE_EXT}"
log_info "输出目录: ${OUTPUT_DIR}"
echo "------------------------------------------"
log_step "使用 flash-extract 模式（含 OCR）"
log_info "正在识别文字..."
echo ""

mineru-open-api flash-extract "$INPUT_FILE_ABS" -o "$OUTPUT_DIR"

echo ""
log_info "✅ 文字提取完成！"
echo ""

if find "$OUTPUT_DIR" -name "*.md" -type f 2>/dev/null | read -r; then
    find "$OUTPUT_DIR" -name "*.md" -type f | sort | while read -r f; do
        echo "  📄 $f"
    done
else
    log_warn "未找到 .md 文件，请查看: ${OUTPUT_DIR}"
fi
echo ""
