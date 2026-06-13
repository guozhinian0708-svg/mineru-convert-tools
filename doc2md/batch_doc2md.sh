#!/bin/bash
# ============================================================
# batch_doc2md.sh — 批量 Word 转 Markdown（保持目录结构）
# ============================================================
# 用法:
#   ./batch_doc2md.sh <文件夹路径>
#
# 功能:
#   - 递归扫描指定文件夹及所有子文件夹
#   - 找到所有 .doc 和 .docx 文件
#   - 批量转换为 .md，保持原始目录层级结构
#
# 示例:
#   ./batch_doc2md.sh ~/Documents/合同归档/
#   ./batch_doc2md.sh ~/Desktop/案件材料/
# ============================================================

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_BASE_DIR="${SCRIPT_DIR}/output"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
log_info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }
log_step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }
log_done()  { echo -e "${GREEN}  OK${NC} $1"; }
log_fail()  { echo -e "${RED}  FAIL${NC} $1"; }

usage() {
    head -17 "$0" | tail -16 | sed 's/^# \?//'
    exit 1
}

SRC_DIR="${1:-}"
if [[ -z "$SRC_DIR" || "$SRC_DIR" == "-h" || "$SRC_DIR" == "--help" ]]; then
    usage
fi

if [[ ! -d "$SRC_DIR" ]]; then
    log_error "文件夹不存在: $SRC_DIR"
    exit 1
fi

SRC_DIR_ABS="$(cd "$SRC_DIR" 2>/dev/null && pwd)"

if ! command -v mineru-open-api &> /dev/null; then
    log_error "未找到 mineru-open-api，请安装: npm install -g mineru-open-api"
    exit 1
fi

# 输出根目录（以源文件夹名命名）
SRC_NAME="$(basename "$SRC_DIR_ABS")"
OUTPUT_ROOT="${OUTPUT_BASE_DIR}/${SRC_NAME}"
if [[ -d "$OUTPUT_ROOT" ]]; then
    OUTPUT_ROOT="${OUTPUT_ROOT}_$(date +%Y%m%d_%H%M%S)"
fi
mkdir -p "$OUTPUT_ROOT"

# ---- 扫描文件 ----
echo ""
echo "=========================================="
echo "  批量 Word → Markdown 转换"
echo "=========================================="
log_info "源文件夹  : ${SRC_DIR_ABS}"
log_info "输出目录  : ${OUTPUT_ROOT}"
echo "------------------------------------------"

log_step "正在扫描 .doc/.docx 文件..."

# 写入临时文件（兼容 bash 3.x）
TMP_LIST=$(mktemp)
find "$SRC_DIR_ABS" -type f \( -iname "*.doc" -o -iname "*.docx" \) | sort > "$TMP_LIST"
TOTAL=$(wc -l < "$TMP_LIST" | tr -d ' ')

if [[ $TOTAL -eq 0 ]]; then
    log_warn "未找到任何 .doc 或 .docx 文件"
    rm -f "$TMP_LIST"
    exit 0
fi

log_info "找到 ${TOTAL} 个文件"
echo ""

# ---- 逐个转换 ----
SUCCESS=0
FAIL=0
CURRENT=0

while IFS= read -r FILE; do
    [[ -z "$FILE" ]] && continue
    CURRENT=$((CURRENT + 1))

    # 相对路径，用于保持目录结构
    REL_PATH="${FILE#$SRC_DIR_ABS/}"
    REL_DIR="$(dirname "$REL_PATH")"
    DOC_NAME="$(basename "$FILE" | sed 's/\.[^.]*$//')"

    # 构建输出目录 = output根 + 相对子目录
    OUT_DIR="$OUTPUT_ROOT/$REL_DIR"
    mkdir -p "$OUT_DIR"

    # 显示进度
    printf "  [%3d/%3d] %s\n" "$CURRENT" "$TOTAL" "$REL_PATH"

    # 选择转换模式
    FILE_EXT=$(echo "${FILE##*.}" | tr '[:upper:]' '[:lower:]')
    MINERU_EXIT=0

    if [[ "$FILE_EXT" == "docx" ]]; then
        mineru-open-api flash-extract "$FILE" -o "$OUT_DIR" > /dev/null 2>&1 || MINERU_EXIT=$?
    else
        mineru-open-api extract "$FILE" -o "$OUT_DIR" -f md > /dev/null 2>&1 || MINERU_EXIT=$?
    fi

    if [[ $MINERU_EXIT -eq 0 ]]; then
        # mineru 输出可能在子目录里，把它提到当前 OUT_DIR
        MD_IN_SUB=$(find "$OUT_DIR" -maxdepth 2 -name "${DOC_NAME}.md" -type f 2>/dev/null | head -1)
        if [[ -n "$MD_IN_SUB" && "$(dirname "$MD_IN_SUB")" != "$OUT_DIR" ]]; then
            mv "$MD_IN_SUB" "${OUT_DIR}/${DOC_NAME}.md" 2>/dev/null || true
        fi
        # 删除 mineru 生成的空子目录
        find "$OUT_DIR" -type d -empty -delete 2>/dev/null || true
        SUCCESS=$((SUCCESS + 1))
    else
        log_fail "$REL_PATH"
        FAIL=$((FAIL + 1))
    fi
done < "$TMP_LIST"

rm -f "$TMP_LIST"

# ---- 汇总 ----
echo ""
echo "=========================================="
log_info "转换完成  总计: ${TOTAL}  成功: ${SUCCESS}  失败: ${FAIL}"
echo "=========================================="
echo ""

log_info "输出目录结构:"
if command -v tree &> /dev/null; then
    tree "$OUTPUT_ROOT" --noreport 2>/dev/null || find "$OUTPUT_ROOT" -type f | sort | sed "s|$OUTPUT_ROOT/|  |"
else
    find "$OUTPUT_ROOT" -type f | sort | sed "s|$OUTPUT_ROOT/|  |"
fi

echo ""
log_info "输出根目录: ${OUTPUT_ROOT}"
echo ""
