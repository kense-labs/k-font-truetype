# k-font-truetype

K1281 · 字体表读取 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

读取单个 TrueType sfnt 的指定表，支持 Unicode cmap 格式 4 和 12、水平度量与行高。按逻辑顺序逐标量查询，缺字返回 0 与 missing 标志，按字宽检查换行。端到端内嵌自主生成的六字形字体。未做复杂塑形、双向重排、字距调整、校验和或完整字体合法性验证。

## 使用与验证

在消费项目运行 `k add kense-labs/k-font-truetype` 和 `k lock`，然后在源码中使用 `import font_truetype;`。

[实现](font_truetype.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

36 字节单表目录，偏移 24–39、长度 0–9、匹配和不匹配两种标签。枚举可用对齐位置并判定剩余范围、错误后旧输出。字形、组合符号、希伯来文、基线与断行仅在端到端覆盖。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
