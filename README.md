# MinerU Convert Tools

基于 [MinerU](https://mineru.net) 的文档格式批量转换工具集。

## 工具列表

| 工具 | 功能 | 用法 |
|------|------|------|
| `doc2md/` | Word (.doc/.docx) → Markdown | `./doc2md/doc2md.sh 文件.docx` |
| `xls2json/` | Excel (.xls/.xlsx) → JSON | `./xls2json/xls2json.sh 文件.xlsx` |
| `img2text/` | 图片 → OCR 文字提取 | `./img2text/img2text.sh 图片.png` |
| `pdf2md/` | PDF → Markdown | `./pdf2md/pdf2md.sh 文件.pdf` |

## 批量转换（保持目录结构）

```bash
# 批量转换整个文件夹内的所有 Word 文档，输出保持原目录结构
./doc2md/batch_doc2md.sh ~/Documents/案件材料/
```

## 前置依赖

```bash
npm install -g mineru-open-api
```

## Token 配置（.doc 文件需要）

1. 访问 https://mineru.net/apiManage/token 获取免费 token
2. 运行 `mineru-open-api auth` 配置

`.docx`、`.xlsx`、图片文件使用 `flash-extract` 模式，**无需 token**。

## License

MIT
