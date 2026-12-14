# Sico Prism — UI Gallery（控件集合演示）

`apps/gallery/gallery.sico` 是一个用纯 **Sico 源码**编写的原生控件集合演示程序，覆盖 `sico:script/ui@1.0.0`（[`../sico/wit/script-ui-v1/ui.wit`](../../../sico/wit/script-ui-v1/ui.wit)）的全部 13 个函数和 `ui_event` 的全部 3 个事件分支：

- **建树与布局**：`window`（720×520）、`column`、`row`
- **控件**：`text`（状态 + 计数）、`button`（`Increment` / `Redraw` / `Reset`）、`dropdown`（`Crimson|Teal|Amber`）、`image_preview`（4×4 BGRA8）、`progress`（`clicks / 10`）
- **状态与渲染**：`set_text`、`set_progress`、`draw_image`、`run`、`poll_event`
- **事件**：`click(id)`、`select(handle, index)`、`closed`

## 构建与运行

假设本仓库与主仓库并列位于同一父目录（`../sico`）：

```powershell
# 1. 构建（script-v0）
Remove-Item .\apps\gallery\gallery.wasm -ErrorAction SilentlyContinue
& ..\sico\target\release\sico.exe build --profile script-v0 `
  -o .\apps\gallery\gallery.wasm .\apps\gallery\gallery.sico

# 2. 以真实窗口运行（必须显式授权 --grant-ui）
& ..\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 .\apps\gallery\gallery.wasm
```

## 抓帧与关闭

渲染器创建的 Win32 窗口默认不调用 `ShowWindow`，且 OS 标题栏为空（标题为 client 区内的 `text` 节点）。因此统一按 PID 操作：

```powershell
# 显示并抓取 client 区（PrintWindow）
.\tools\show-capture.ps1 -ProcessId <runner_pid> -Out .\reference\gallery\gallery-default.png

# 发送 WM_CLOSE，让事件循环收到 ui_event.closed 干净退出
.\tools\close-window.ps1 -ProcessId <runner_pid>
```

## 已知平台限制

- 下拉框选中值文本渲染与 `ui_event.select` 事件派发尚未在 `sico-ui-renderer-d2d` / runner 端接通（`RFC-0052-A3`）。
- 按钮尚未提供显式主/次角色 API，目前均走统一按钮样式。
- `sico-ui-renderer-d2d` 当前已使用 `prism-v1` 令牌集（`STEP-0716`）。
