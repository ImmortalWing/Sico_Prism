# Sico Prism UI Gallery v2（`ui@2.0.0`）

> 状态：已完成 5 页签完整实现、`gallery-v2.sapp`（`0.2.0`）打包、`exit=121` 默认拒绝校验与 6 张双进程确定性参考帧（独立于冻结的 v1 `apps/gallery/gallery.sico` 与 `reference/gallery/`）。

本示例直接消费 `../sico` 的 `sico:script/ui@2.0.0` 全部 8 个新控件：
`card`、`divider`、`checkbox`、`toggle`、`slider`、`text_input`、`scroll`、`tabs`，并按 [`apps/gallery/V2-PLAN.md`](../gallery/V2-PLAN.md) 实现完整 5 页签：

- **Tab 0 · 总览**：品牌卡片 + 复选框/开关/主次按钮/进度条 + 滑块/中文输入框。
- **Tab 1 · 控件**：`primary` / `secondary` / `disabled` 按钮层级 + `dropdown` / `checkbox` / `toggle` / `text_input` / `slider`。
- **Tab 2 · 布局**：嵌套 `card` + `divider` + 受限 `scroll`（`880×340` `PushAxisAlignedClip` 裁剪）。
- **Tab 3 · 反馈**：0% / 40% / 100% 进度条 + 语义状态文案 + 24×12 premultiplied BGRA8 `prism-v2` 色带预览图。
- **Tab 4 · 令牌**：`prism-v2` 双主色（陶土橘 `#C2410C` / 钴蓝 `#2563EB`）对比度与三材质（Mica / Prism / Glass 不透明降级）说明。

## 运行与导出

```powershell
# 编译、打包、验证 default-deny（exit=121）并导出 6 张双进程确定性参考帧
powershell -NoProfile -ExecutionPolicy Bypass -File tools/export-gallery-v2.ps1
# 交互窗口（可选 --theme terracotta-mica | cobalt-prism）
sico-runner --json --grant-ui --show-window --theme terracotta-mica apps/gallery-v2/gallery-v2.wasm
```

参考帧清单与 SHA-256 见 [`reference/gallery-v2/README.md`](../../reference/gallery-v2/README.md)。
