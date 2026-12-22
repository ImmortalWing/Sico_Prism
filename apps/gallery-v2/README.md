# Sico Prism UI Gallery v2（`ui@2.0.0`）

> 状态：初版骨架已创建（独立于冻结的 v1 `apps/gallery/gallery.sico` 与 `reference/gallery/`）。

本示例直接消费 `../sico` `dev` 分支上已接线的 `sico:script/ui@2.0.0` 全部 8 个新控件：
`card`、`divider`、`checkbox`、`toggle`、`slider`、`text_input`、`scroll`、`tabs`。

运行方式（在具备已构建 `sico.exe` 与 `sico-runner.exe` 的主机上）：

```powershell
# 编译
sico build --profile script-v0 apps/gallery-v2/gallery-v2.sico -o apps/gallery-v2/gallery-v2.wasm
# 默认拒绝验证（不传 --grant-ui 应拒绝）
sico-runner --json apps/gallery-v2/gallery-v2.wasm
# 离线帧导出 / 交互窗口
sico-runner --json --grant-ui --show-window apps/gallery-v2/gallery-v2.wasm
```

注：运行时渲染器当前仍默认使用冻结的 `prism-v1.1` 色彩；`prism-v2` 陶土橘/钴蓝双主色与 Mica/Prism/Glass 三材质定义已先行落入 `../sico/crates/sico-ui-renderer-d2d/src/theme.rs`（`supports_backdrop_blur: false` 诚实标记）。
