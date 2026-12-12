# 字体表读取接口草案

建议导入名为 `font_truetype`。以下为讨论用伪签名，未承诺 K ABI。

```text
read_table(input, options) -> Result
truetype_diagnostic(error) -> Diagnostic
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 字形数据和文字片段，首个夹具使用「为字体表读取构造最小有效字形数据和文字片段，调用 read_table。对照组覆盖混合方向文本和组合字符」 |
| 成功 | 返回排版或字形结果，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。缺失字形必须可识别或回退 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
