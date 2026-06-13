#!/bin/bash
# ============================================================
# pdf2md.sh — PDF 转 Markdown 脚本（基于 MinerU）
# ============================================================
# 用法:
#   ./pdf2md.sh <PDF文件路径> [选项]
#
# 选项:
#   -a, --api-url    MinerU API 地址（默认自动检测 http://localhost:8000）
#   -m, --method    解析方法: auto(默认) | txt | ocr（仅本地模式有效）
#   -b, --backend   后端引擎（本地模式默认 hybrid-auto-engine）
#   -l, --lang      OCR 语言: ch(默认) | en | japan 等
#   --no-formula    禁用公式识别
#   --no-table      禁用表格识别
#   -s, --start     起始页（从0开始）
#   -e, --end       结束页
#
# 示例:
#   ./pdf2md.sh ~/Documents/报告.pdf
#   ./pdf2md.sh ~/Documents/报告.pdf -a http://192.168.1.100:8000
#   ./pdf2md.sh ~/Documents/扫描件.pdf --no-formula
# ============================================================

set -euo pipefail

# ---- 路径配置 ----
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_BASE_DIR="${SCRIPT_DIR}/output"

# ---- 颜色 ----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ---- 打印函数 ----
log_info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# ---- 使用说明 ----
usage() {
    head -24 "$0" | grep '^#' | sed 's/^# \?//'
    exit 1
}

# ---- 参数解析 ----
if [[ $# -lt 1 ]]; then
    usage
fi

INPUT_PDF=""
API_URL=""
METHOD="auto"
BACKEND="hybrid-auto-engine"
LANG="ch"
ENABLE_FORMULA="true"
ENABLE_TABLE="true"
START_PAGE=""
END_PAGE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--api-url)
            API_URL="$2"; shift 2 ;;
        -m|--method)
            METHOD="$2"; shift 2 ;;
        -b|--backend)
            BACKEND="$2"; shift 2 ;;
        -l|--lang)
            LANG="$2"; shift 2 ;;
        --no-formula)
            ENABLE_FORMULA="false"; shift ;;
        --no-table)
            ENABLE_TABLE="false"; shift ;;
        -s|--start)
            START_PAGE="$2"; shift 2 ;;
        -e|--end)
            END_PAGE="$2"; shift 2 ;;
        -h|--help)
            usage ;;
        -*)
            log_error "未知选项: $1"
            usage ;;
        *)
            if [[ -z "$INPUT_PDF" ]]; then
                INPUT_PDF="$1"
            else
                log_error "多余的参数: $1"
                usage
            fi
            shift ;;
    esac
done

# ---- 输入校验 ----
if [[ -z "$INPUT_PDF" ]]; then
    log_error "请提供 PDF 文件路径"
    usage
fi

if [[ ! -f "$INPUT_PDF" ]]; then
    log_error "文件不存在: $INPUT_PDF"
    exit 1
fi

# 获取绝对路径
INPUT_PDF_ABS="$(cd "$(dirname "$INPUT_PDF")" 2>/dev/null && pwd)/$(basename "$INPUT_PDF")" || INPUT_PDF_ABS="$INPUT_PDF"

# ---- 自动检测 API ----
if [[ -z "$API_URL" ]]; then
    # 优先检测本地 Docker API
    if curl -sf --connect-timeout 2 "http://localhost:8000/docs" > /dev/null 2>&1; then
        API_URL="http://localhost:8000"
        log_info "检测到本地 MinerU API 服务: ${API_URL}"
    fi
fi

# ---- 输出目录 ----
PDF_NAME="$(basename "$INPUT_PDF" | sed 's/\.[^.]*$//')"
SAFE_NAME=$(perl -CSA -e '
    $name = $ARGV[0];
    $name =~ s/[^\w\-]/-/g;
    $name =~ s/-{2,}/-/g;
    $name =~ s/^-//;
    $name = substr($name, 0, 80);
    print $name;
' "$PDF_NAME" 2>/dev/null)

if [[ -z "$SAFE_NAME" ]]; then
    SAFE_NAME="pdf-$(date +%Y%m%d-%H%M%S)"
fi
OUTPUT_DIR="${OUTPUT_BASE_DIR}/${SAFE_NAME}"

if [[ -d "$OUTPUT_DIR" ]]; then
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    OUTPUT_DIR="${OUTPUT_BASE_DIR}/${SAFE_NAME}_${TIMESTAMP}"
fi

mkdir -p "$OUTPUT_DIR"

# ---- 构建 mineru 命令 ----
MINERU_CMD="mineru -p \"${INPUT_PDF_ABS}\" -o \"${OUTPUT_DIR}\""

# 如果指定了 API URL，使用远程模式
if [[ -n "$API_URL" ]]; then
    MINERU_CMD="$MINERU_CMD --api-url \"${API_URL}\""
else
    MINERU_CMD="$MINERU_CMD -m ${METHOD} -b ${BACKEND} -l ${LANG}"
fi

# 公式/表格开关
if [[ "$ENABLE_FORMULA" == "false" ]]; then
    MINERU_CMD="$MINERU_CMD -f false"
fi
if [[ "$ENABLE_TABLE" == "false" ]]; then
    MINERU_CMD="$MINERU_CMD -t false"
fi

# 页面范围
if [[ -n "$START_PAGE" ]]; then
    MINERU_CMD="$MINERU_CMD -s $START_PAGE"
fi
if [[ -n "$END_PAGE" ]]; then
    MINERU_CMD="$MINERU_CMD -e $END_PAGE"
fi

# ---- 执行转换 ----
echo "=========================================="
echo "  PDF → Markdown 转换（MinerU）"
echo "=========================================="
log_info "输入文件: ${INPUT_PDF_ABS}"
log_info "输出目录: ${OUTPUT_DIR}"
if [[ -n "$API_URL" ]]; then
    log_info "API 模式: ${API_URL}"
else
    log_info "本地模式: backend=${BACKEND}, method=${METHOD}, lang=${LANG}"
fi
log_info "公式识别: ${ENABLE_FORMULA}"
log_info "表格识别: ${ENABLE_TABLE}"
if [[ -n "$START_PAGE" || -n "$END_PAGE" ]]; then
    log_info "页面范围: ${START_PAGE:-0} - ${END_PAGE:-末尾}"
fi
echo "------------------------------------------"

log_info "正在转换，请稍候..."
echo ""

eval "$MINERU_CMD"

# ---- 结果展示 ----
echo ""
echo "=========================================="
log_info "转换完成！"
echo "=========================================="

MD_FILES=$(find "$OUTPUT_DIR" -name "*.md" -type f 2>/dev/null | sort)

if [[ -n "$MD_FILES" ]]; then
    log_info "生成的 Markdown 文件:"
    echo ""
    while IFS= read -r md_file; do
        rel_path="${md_file#"$OUTPUT_DIR/"}"
        echo "  📄 ${OUTPUT_DIR}/${rel_path}"
    done <<< "$MD_FILES"
    echo ""
    MD_COUNT=$(echo "$MD_FILES" | wc -l | tr -d ' ')
    log_info "共生成 ${MD_COUNT} 个 Markdown 文件"
else
    log_warn "未找到 .md 文件，请查看输出目录: ${OUTPUT_DIR}"
fi

echo ""
log_info "输出目录: ${OUTPUT_DIR}"
