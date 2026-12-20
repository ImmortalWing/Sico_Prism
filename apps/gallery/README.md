# Sico Prism — UI Gallery（控件集合与视觉规范演示）

`apps/gallery/gallery.sico` 是一个用纯 **Sico 源码**（`script-v0`）编写的 Sico Prism 原生控件集合演示程序，运行于 `sico:script/ui@1.1`（[`../sico/wit/script-ui-v1/ui.wit`](../../../sico/wit/script-ui-v1/ui.wit)），使用 `prism-v1.1` 设计令牌、语义按钮角色与事件阻塞等待模型：

- **窗口与布局**：880×560 参考桌面窗口（`DESIGN.md §4`），标题区 + 左右双栏工作区（`row`）+ 底部状态与全宽进度条
- **实时 BGRA8 画布预览**（360×240，6px 圆角裁剪、`border-strong` 边框）：纯 Sico 源码生成 4 套 `prism-v1.1` 视觉画面
  - **Brand Prism**：石墨卡片、入射光束、Prism 青棱镜（`#007C83` / `#18B7B0`）与三条折射线
  - **Core Palette**：`DESIGN.md §3.1` 核心 8 色票网格
  - **Semantic States**：进行中（Teal）/ 成功（Emerald）/ 警告（Amber）/ 错误（Crimson）四象限状态卡
  - **Spectrum Check**：8 阶 Graphite → Teal → Warm Paper 色带（BGRA8 通道顺序校验）
- **交互控件与角色层次**（`sico.ui.button_role` + `ui_role`）：
  - **唯一主按钮（`ui_role.primary`）**：`Complete`（右侧动作区主操作，Teal 填充 + 白色文字）
  - **次按钮（`ui_role.secondary`）**：4 个模式切换按钮（`Prism` / `Palette` / `States` / `Ramp`）与 2 个辅助进度按钮（`+20%` / `Reset`）（Surface 填充 + `#858B91` 强边框）
  - **下拉框与进度条**：模式下拉框（支持弹出选项列表与 `select(handle, index)` 切换）、实时状态行、元数据行与确定性进度条
- **事件循环**：通过 `sico.ui.wait_event(1000)` 空闲阻塞等待，处理 `ui_event` 全部 4 个分支：`click(id)`、`select(handle, index)`、`closed`、`focus(id)`

![Sico Prism UI Gallery](../../reference/gallery/default.png)

更多参考帧与确定性导出记录见 [`reference/gallery/README.md`](../../reference/gallery/README.md)。

## 构建、运行与导出

在 `Sico_Prism` 根目录执行（假设 `../sico` 已构建最新 `sico.exe` 与 `sico-runner.exe`）：

```powershell
# 一键构建并打开真实窗口运行（默认进入 Brand Prism 视图；显式传入 --show-window）
.\tools\run-app.ps1 -App gallery

# 仅编译 apps/gallery/gallery.wasm
.\tools\run-app.ps1 -App gallery -BuildOnly

# 启动时指定初始视图（palette / states / spectrum / complete）
.\tools\run-app.ps1 -App gallery -Mode palette

# 导出 4 张 880x560 参考帧（双进程 --dump-frame 确定性导出 + --show-window DPI 96 核验）
.\tools\export-gallery.ps1
```

## 抓帧与关闭

在显式 `--show-window` 打开真实窗口后，可按 PID 抓帧并关闭窗口（或使用 `--dump-frame` 进行无头离线帧导出）：

```powershell
.\tools\show-capture.ps1 -ProcessId <runner_pid> -Out .\reference\gallery\default.png
.\tools\close-window.ps1 -ProcessId <runner_pid>
```
