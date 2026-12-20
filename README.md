# k-font-truetype

K1281 · 字体表读取 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

读取单个 TrueType sfnt 的指定表，支持 Unicode cmap 格式 4 和 12、水平度量与行高。按逻辑顺序逐标量查询，缺字返回 0 与 missing 标志，按字宽检查换行。端到端内嵌自主生成的六字形字体。未做复杂塑形、双向重排、字距调整、校验和或完整字体合法性验证。

## 架构与安装

公开接口与实现位于 [`font_truetype.k`](font_truetype.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import font_truetype;`：

```sh
k add kense-labs/k-font-truetype --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](font_truetype.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：36 字节单表目录，偏移 24–39、长度 0–9、匹配和不匹配两种标签。枚举可用对齐位置并判定剩余范围、错误后旧输出。字形、组合符号、希伯来文、基线与断行仅在端到端覆盖。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
