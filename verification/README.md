# 有限域契约验证

- 实现提交 `2d7b261d572904069fd7157fb6579a1f3785827f`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为读取单个 TrueType sfnt 的指定表，支持 Unicode cmap 格式 4 和 12、水平度量与行高。按逻辑顺序逐标量查询，缺字返回 0 与 missing 标志，按字宽检查换行。端到端内嵌自主生成的六字形字体。未做复杂塑形、双向重排、字距调整、校验和或完整字体合法性验证。
- [独立判据及枚举](model.k) 生成 320 个观察值，期望为真的有 15 个，为假的有 305 个。
- 输入边界为36 字节单表目录，偏移 24–39、长度 0–9、匹配和不匹配两种标签。枚举可用对齐位置并判定剩余范围、错误后旧输出。字形、组合符号、希伯来文、基线与断行仅在端到端覆盖。
- 契约文件 SHA-256 为 `e8d510307b504b895d48d3c8e40596beeb3ffd16a19fc8cff5f49331b69cf3cb`。

## 结果

```text
states: 639 generated, 320 distinct, 0 left on queue, depth 2
actions (times enabled): Done=319 Evaluate=319
VERDICT: PASS
states: 641 generated, 321 distinct, 0 left on queue, depth 2
actions (times enabled): Done=320 Evaluate=320
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `len > data.len - off` 改为 `len >= data.len - off` 后，第 96 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
