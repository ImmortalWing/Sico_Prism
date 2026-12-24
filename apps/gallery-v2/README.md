# Sico Prism UI Gallery v2（`ui@2.0.0`）

> 状态：已完成 5 页签完整实现、`gallery-v2.sapp`（`0.2.0`）打包、`exit=121` 默认拒绝校验与 11 张双进程确定性参考帧（独立于冻结的 v1 `apps/gallery/gallery.sico` 与 `reference/gallery/`）。

本示例直接消费 `../sico` 的 `sico:script/ui@2.0.0` 全部 8 个新控件：
`card`、`divider`、`checkbox`、`toggle`、`slider`、`text_input`、`scroll`、`tabs`，提供 5 页签：

- **Tab 0 · 总览**：品牌卡片 + 复选框/开关/主次按钮/进度条 + 滑块/中文输入框。
- **Tab 1 · 控件**：`primary` / `secondary` / `disabled` 按钮层级 + `dropdown` / `checkbox` / `toggle` / `text_input` / `slider`。
- **Tab 2 · 布局**：嵌套 `card` + `divider` + 受限 `scroll`（`880×340` `PushAxisAlignedClip` 裁剪）。
- **Tab 3 · 反馈**：0% / 40% / 100% 进度条 + 语义状态文案 + 24×12 premultiplied BGRA8 `prism-v2` 色带预览图。
- **Tab 4 · 令牌**：`prism-v2` 双主色（陶土橘 `#C2410C` / 钴蓝 `#2563EB`）对比度与三材质（Mica / Prism / Glass 应用内背景模糊）说明。

## 运行与导出

```powershell
# 编译、比对重建包、验证 default-deny（exit=121）并导出 11 张双进程确定性参考帧
pwsh -NoProfile -File tools/export-gallery-v2.ps1
# 交互窗口，脚本同步传给渲染器与应用的主题选择器
pwsh -NoProfile -File tools/run-app.ps1 -App gallery-v2 -Theme cobalt-glass
```

参考帧清单与 SHA-256 见 [`reference/gallery-v2/README.md`](../../reference/gallery-v2/README.md)。

双击运行时默认陶土橘与云母。直接运行 WASM 时可在应用路径后传入 `-- --initial-theme cobalt-glass`。总览的 `--dump-theme` 用于生成同一主题的离屏帧。

对应 Sico 主仓提交 `2940a5d`。重建需要支持 `sico-app pack --script --fuel 10000000` 的工具链。Gallery v2 显式请求 1,000 万 fuel，仍受宿主上限约束。空闲等待超时时跳过状态文本处理，预算耗尽仍会以 125 退出。

[Tab、侧边栏和控件动效计划](../../DESIGN.md#74-交互动效计划待实现)
