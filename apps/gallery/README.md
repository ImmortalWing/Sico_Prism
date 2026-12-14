# Sico Prism — UI Gallery（控件集合与视觉规范演示）

`apps/gallery/gallery.sico` 是一个用纯 **Sico 源码**（`script-v0`）编写的 Sico Prism 原生控件集合演示程序，覆盖 `sico:script/ui@1.0.0`（[`../sico/wit/script-ui-v1/ui.wit`](../../../sico/wit/script-ui-v1/ui.wit)）的全部 13 个函数和 `ui_event` 的全部 3 个事件分支：

- **窗口与布局**：880×560 参考桌面窗口（`DESIGN.md §5.2`），标题区 + 左右双栏工作区（`Row`）+ 底部状态与全宽进度条
- **实时 BGRA8 画布预览**（360×240，6px 圆角裁剪）：纯 Sico 源码生成 4 套 `prism-v1` 视觉画面
  - **Brand Prism**：石墨卡片、入射光束、Prism 青棱镜（`#007C83` / `#18B7B0`）与三条折射线（`DESIGN.md §2.2`）
  - **Core Palette**：`DESIGN.md §3.1` 核心 8 色票网格
  - **Semantic States**：进行中（Teal）/ 成功（Emerald）/ 警告（Amber）/ 错误（Crimson）四象限状态卡
  - **Spectrum Check**：8 阶 Graphite → Teal → Warm Paper 色带（BGRA8 通道顺序校验）
- **交互控件**：模式下拉框（同步显示当前选中项）、4 个模式切换按钮（`Prism` / `Palette` / `States` / `Ramp`）、3 个进度控制按钮（`+20%` / `Complete` / `Reset`）、实时状态行、元数据行与确定性进度条
- **事件**：`click(id)`、`select(handle, index)`、`closed`

![Sico Prism UI Gallery](../../reference/gallery/default.png)

更多参考帧见 [`reference/gallery/README.md`](../../reference/gallery/README.md)。

## 构建与运行

在 `Sico_Prism` 根目录执行（假设 `../sico` 已构建 `sico.exe` 与 `sico-runner.exe`）：

```powershell
# 一键构建并运行（默认进入交互式 Brand Prism 视图）
.\tools\run-app.ps1 -App gallery

# 仅编译
.\tools\run-app.ps1 -App gallery -BuildOnly

# 启动时指定初始视图（palette / states / spectrum / complete）
"" | & ..\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 .\apps\gallery\gallery.wasm -- palette
```

## 抓帧与关闭

渲染器创建的 Win32 窗口默认隐藏且 OS 标题栏为空，统一按 PID 操作：

```powershell
.\tools\show-capture.ps1 -ProcessId <runner_pid> -Out .\reference\gallery\default.png
.\tools\close-window.ps1 -ProcessId <runner_pid>
```

## 已知平台限制

- 下拉框弹出菜单交互与 `ui_event.select` 鼠标派发仍待 `RFC-0052-A3` 在渲染器/runner 端接通；当前下拉框已默认显示选中文本，并可通过右侧模式按钮切换所有视图。
- 主/次按钮显式语义角色尚未合入 `ui.wit`，目前所有按钮使用统一 Prism 主按钮样式（青色填充 + 1px 深青描边 + 垂直居中文字）。
