#!/bin/bash
# ============================================================
# doc2md.sh — Word 文档转 Markdown 脚本（基于 MinerU）
# ============================================================
# 用法:
#   ./doc2md.sh <Word文件路径> [选项]
#
# 选项:
#   -o, --output     输出目录（默认: 脚本所在目录/output/）
#   -l, --lang       语言: ch(默认) | en | japan 等
#   -m, --model      解析模型（仅 extract 模式）: vlm | pipeline(默认)
#   --no-formula     禁用公式识别
#   --no-table       禁用表格识别
#   -h, --help       显示帮助
#
# 示例:
#   ./doc2md.sh ~/Documents/报告.docx
#   ./doc2md.sh ~/Documents/旧文档.doc
#   ./doc2md.sh ~/Documents/合同.docx -o ~/Desktop/output/
#   ./doc2md.sh ~/Documents/论文.doc -m vlm
#
# 说明:
#   .docx 文件 → 使用 flash-extract（免费，无需 token，速度快）
#   .doc  文件 → 使用 extract（需要 MinerU token，支持更多格式）
#
# 获取 MinerU token: https://mineru.net/apiManage/token
# 配置 token: mineru-open-api auth
# ============================================================

set -euo pipefail

# ---- 路径配置 ----
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_BASE_DIR="${SCRIPT_DIR}/output"

# ---- 颜色 ----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# ---- 打印函数 ----
log_info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }
log_step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

# ---- 使用说明 ----
usage() {
    head -41 "$0" | grep '^#' | sed 's/^# \?//'
    exit 1
}

# ---- 参数解析 ----
INPUT_FILE=""
OUTPUT_DIR=""
LANG="ch"
MODEL="pipeline"
ENABLE_FORMULA="true"
ENABLE_TABLE="true"

while [[ $# -gt 0 ]]; do
    case "$1" in
        -o|--output)
            OUTPUT_DIR="$2"; shift 2 ;;
        -l|--lang)
            LANG="$2"; shift 2 ;;
        -m|--model)
            MODEL="$2"; shift 2 ;;
        --no-formula)
            ENABLE_FORMULA="false"; shift ;;
        --no-table)
            ENABLE_TABLE="false"; shift ;;
        -h|--help)
            usage ;;
        -*)
            log_error "未知选项: $1"
            usage ;;
        *)
            if [[ -z "$INPUT_FILE" ]]; then
                INPUT_FILE="$1"
            else
                log_error "多余的参数: $1"
                usage
            fi
            shift ;;
    esac
done

# ---- 输入校验 ----
if [[ -z "$INPUT_FILE" ]]; then
    log_error "请提供 Word 文件路径（.doc 或 .docx）"
    echo ""
    usage
fi

if [[ ! -f "$INPUT_FILE" ]]; then
    log_error "文件不存在: $INPUT_FILE"
    exit 1
fi

# 获取绝对路径
INPUT_FILE_ABS="$(cd "$(dirname "$INPUT_FILE")" 2>/dev/null && pwd)/$(basename "$INPUT_FILE")" || INPUT_FILE_ABS="$INPUT_FILE"

# 获取文件扩展名（小写）
FILE_EXT=$(echo "${INPUT_FILE##*.}" | tr '[:upper:]' '[:lower:]')

# ---- 文件类型检查 ----
if [[ "$FILE_EXT" != "doc" && "$FILE_EXT" != "docx" ]]; then
    log_error "不支持的文件类型: .${FILE_EXT}"
    log_info "支持的格式: .doc（需 token）、.docx"
    exit 1
fi

# ---- 检查 mineru-open-api 是否已安装 ----
if ! command -v mineru-open-api &> /dev/null; then
    log_error "未找到 mineru-open-api 命令"
    log_info "请安装: npm install -g mineru-open-api"
    exit 1
fi

# ---- 输出目录 ----
DOC_NAME="$(basename "$INPUT_FILE" | sed 's/\.[^.]*$//')"
# 清理文件名中的特殊字符
SAFE_NAME=$(echo "$DOC_NAME" | sed 's/[^a-zA-Z0-9_\-一-鿿]/-/g' | sed 's/-\{2,\}/-/g' | sed 's/^-//' | head -c 80)

if [[ -z "$SAFE_NAME" ]]; then
    SAFE_NAME="doc-$(date +%Y%m%d-%H%M%S)"
fi

if [[ -z "$OUTPUT_DIR" ]]; then
    OUTPUT_DIR="${OUTPUT_BASE_DIR}/${SAFE_NAME}"
else
    OUTPUT_DIR="${OUTPUT_DIR}/${SAFE_NAME}"
fi

if [[ -d "$OUTPUT_DIR" ]]; then
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    OUTPUT_DIR="${OUTPUT_DIR}_${TIMESTAMP}"
fi

mkdir -p "$OUTPUT_DIR"

# ---- 构建并执行转换命令 ----
echo ""
echo "=========================================="
echo "  Word → Markdown 转换（MinerU）"
echo "=========================================="
log_info "输入文件: ${INPUT_FILE_ABS}"
log_info "文件类型: .${FILE_EXT}"
log_info "输出目录: ${OUTPUT_DIR}"
echo "------------------------------------------"

if [[ "$FILE_EXT" == "docx" ]]; then
    # ---- .docx: 使用 flash-extract（免费、无需 token）----
    log_step "使用 flash-extract 模式（免费，无需 token）"
    log_info "语言: ${LANG}"
    log_info "公式识别: ${ENABLE_FORMULA}"
    log_info "表格识别: ${ENABLE_TABLE}"
    echo ""

    # 构建扩展参数（通过环境变量或忽略）
    # flash-extract 默认启用公式和表格识别
    log_info "正在转换，请稍候..."

    MINERU_EXIT_CODE=0
    mineru-open-api flash-extract "$INPUT_FILE_ABS" \
        --language "$LANG" \
        -o "$OUTPUT_DIR" || MINERU_EXIT_CODE=$?

    if [[ $MINERU_EXIT_CODE -ne 0 ]]; then
        echo ""
        log_warn "flash-extract 转换失败（退出码: ${MINERU_EXIT_CODE}）"
        log_info "可能原因: 文件过大（超过10MB/20页）、网络问题、或文件损坏"
        log_info "建议尝试: 使用 extract 模式（需要 token）"
        echo ""
        log_info "获取 MinerU token: https://mineru.net/apiManage/token"
        log_info "配置 token: mineru-open-api auth"
        exit $MINERU_EXIT_CODE
    fi

else
    # ---- .doc: 使用 extract（需要 token）----
    log_step "使用 extract 模式（需要 token）"

    # 检查 token
    TOKEN_STATUS=$(mineru-open-api auth --verify 2>&1) || true
    if echo "$TOKEN_STATUS" | grep -qi "not configured\|no token\|invalid\|fail"; then
        echo ""
        log_error "未配置有效的 MinerU token，.doc 文件需要 token 才能转换"
        echo ""
        log_info "配置步骤:"
        log_info "  1. 访问 https://mineru.net/apiManage/token 获取 token"
        log_info "  2. 运行: mineru-open-api auth"
        log_info "  3. 输入你的 token 完成配置"
        log_info "  4. 重新运行本脚本"
        echo ""
        log_info "临时使用（环境变量方式）:"
        log_info "  export MINERU_TOKEN=\"your-token\""
        log_info "  ./doc2md.sh \"$INPUT_FILE\""
        exit 1
    fi

    log_info "解析模型: ${MODEL}"
    log_info "语言: ${LANG}"
    log_info "公式识别: ${ENABLE_FORMULA}"
    log_info "表格识别: ${ENABLE_TABLE}"
    echo ""

    # 构建可选参数
    EXTRA_FLAGS=""
    [[ "$ENABLE_FORMULA" == "false" ]] && EXTRA_FLAGS="$EXTRA_FLAGS --no-formula"
    # extract 模式表格和公式默认开启，需要时可通过额外参数控制

    log_info "正在转换，请稍候..."

    MINERU_EXIT_CODE=0
    mineru-open-api extract "$INPUT_FILE_ABS" \
        --model "$MODEL" \
        --language "$LANG" \
        -o "$OUTPUT_DIR" \
        -f md || MINERU_EXIT_CODE=$?

    if [[ $MINERU_EXIT_CODE -ne 0 ]]; then
        echo ""
        log_error "extract 转换失败（退出码: ${MINERU_EXIT_CODE}）"
        log_info "请检查: 1) token 是否有效 2) 文件是否正常 3) 网络连接"
        exit $MINERU_EXIT_CODE
    fi
fi

# ---- 结果展示 ----
echo ""
echo "=========================================="
log_info "✅ 转换完成！"
echo "=========================================="

# 查找生成的 md 文件
MD_FILES=$(find "$OUTPUT_DIR" -name "*.md" -type f 2>/dev/null | sort)

if [[ -n "$MD_FILES" ]]; then
    while IFS= read -r md_file; do
        MD_COUNT=$(echo "$MD_FILES" | wc -l | tr -d ' ')
        # 移动 md 文件到输出根目录（如果不在根目录）
        MD_BASENAME=$(basename "$md_file")
        if [[ "$(dirname "$md_file")" != "$OUTPUT_DIR" ]]; then
            TARGET_PATH="${OUTPUT_DIR}/${SAFE_NAME}.md"
            # 避免覆盖
            if [[ -f "$TARGET_PATH" ]]; then
                TARGET_PATH="${OUTPUT_DIR}/${SAFE_NAME}_$(date +%H%M%S).md"
            fi
            cp "$md_file" "$TARGET_PATH"
            log_info "输出文件: ${TARGET_PATH}"
        else
            log_info "输出文件: ${md_file}"
        fi
    done <<< "$MD_FILES"
else
    log_warn "未找到 .md 文件，请查看输出目录: ${OUTPUT_DIR}"
fi

echo ""
log_info "输出目录: ${OUTPUT_DIR}"
echo ""
