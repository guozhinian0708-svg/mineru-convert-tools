# doc2md — Word 文档转 Markdown

基于 [MinerU](https://mineru.net) 的 Word 文档（`.doc` / `.docx`）转 Markdown 脚本。

## 快速开始

```bash
# 转换 .docx 文件（免费，无需 token）
./doc2md.sh ~/Documents/报告.docx

# 转换 .doc 文件（需要 MinerU token）
./doc2md.sh ~/Documents/旧文档.doc
```

## 前置条件

```bash
npm install -g mineru-open-api
```

## 模式对比

| 文件格式 | 使用模式 | 需要 token | 速度 |
|---------|---------|-----------|------|
| `.docx` | `flash-extract` | 不需要 | 快 |
| `.doc` | `extract` | 需要 | 正常 |

> `.doc` 文件需要 MinerU token，前往 https://mineru.net/apiManage/token 获取，然后运行 `mineru-open-api auth` 配置。

## 常用选项

| 选项 | 说明 | 默认值 |
|------|------|--------|
| `-o` | 输出目录 | `./output/` |
| `-l` | 语言 | `ch` |
| `-m` | 模型（仅 .doc） | `pipeline` |
| `-h` | 帮助 | - |

## 示例

```bash
# 基础转换
./doc2md.sh ~/Documents/合同.docx

# 指定输出位置
./doc2md.sh ~/Documents/论文.doc -o ~/Desktop/md/

# 英文文档
./doc2md.sh ~/Documents/report.docx -l en

# VLM 高精度模式（.doc 文件）
./doc2md.sh ~/Documents/旧文档.doc -m vlm
```
