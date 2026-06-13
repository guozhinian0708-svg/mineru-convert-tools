# pdf2md — PDF 转 Markdown 工具

基于 [MinerU](https://github.com/opendatalab/MinerU) 的命令行脚本，将 PDF 文件转换为高质量的 Markdown 文件。

## 前置条件

- 已安装 MinerU CLI（当前环境已安装 v3.2.3）

## 用法

```bash
# 基本用法
./pdf2md.sh <PDF文件路径>

# 指定解析方法（auto / txt / ocr）
./pdf2md.sh <PDF文件路径> -m ocr

# 指定后端引擎
./pdf2md.sh <PDF文件路径> -b pipeline

# 英文文档
./pdf2md.sh <PDF文件路径> -l en

# 禁用公式/表格识别
./pdf2md.sh <PDF文件路径> --no-formula --no-table

# 指定页面范围（从第1页到第10页）
./pdf2md.sh <PDF文件路径> -s 0 -e 9
```

## 参数说明

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `-m, --method` | 解析方法: auto / txt / ocr | auto |
| `-b, --backend` | 后端引擎: hybrid-auto-engine / pipeline / vlm-auto-engine | hybrid-auto-engine |
| `-l, --lang` | OCR 语言: ch / en / japan 等 | ch |
| `--no-formula` | 禁用公式识别 | 启用 |
| `--no-table` | 禁用表格识别 | 启用 |
| `-s, --start` | 起始页（从 0 开始） | 0 |
| `-e, --end` | 结束页 | 末尾 |

## 输出

转换后的 Markdown 文件存放在 `output/` 子目录下，按源文件名组织。
