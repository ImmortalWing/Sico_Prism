# Sico Prism

**Sico Prism**（简称 **Prism**）是 Sico 原生桌面 UI 的视觉语言、组件设计体系以及配套的参考应用与视觉证据仓库。
标语：**Code in. Interface out.**（让代码，清晰成面。）

![Sico Prism UI Gallery](./reference/gallery/default.png)

## 与主仓库 `sico` 的联动关系

本仓库（`Sico_Prism`）与主仓库（`sico`）默认并列放置在同一父目录下（`../sico`）：

- **`sico`（基座仓库）** 独立自包含，负责语言、编译器（`sico.exe`）、runner（`sico-runner.exe`）、`sico:script/ui@1` 能力面与 Direct2D/Win32 渲染器（`crates/sico-ui-renderer-d2d`，采用 `prism-v1` 令牌集），不反向依赖本仓库。
- **`Sico_Prism`（上层设计系统与应用仓库）** 运行在 `sico` 基座之上，持有视觉设计真源（[`DESIGN.md`](./DESIGN.md)）、主干任务清单（[`STEPS.md`](./STEPS.md)）、参考应用（`apps/converter/`、`apps/gallery/`）、窗口抓帧工具与视觉参考帧（`reference/`）。

核心文档入口：

- 设计真源：[`DESIGN.md`](./DESIGN.md)
- 主干任务：[`STEPS.md`](./STEPS.md)
- 完成合同与验收标准：[`AGENTS.md`](./AGENTS.md)
- 主仓库架构与踩坑汇总：[`../sico/docs/ARCHITECTURE-AND-PITFALLS.md`](../sico/docs/ARCHITECTURE-AND-PITFALLS.md)

## 目录结构

```text
Sico_Prism/
├── apps/
│   ├── converter/         # PRJ-0001：GUI 格式转换器（Prism 参考应用）
│   └── gallery/           # UI Gallery：覆盖 ui@1 全部 13 函数的控件集合演示
├── reference/
│   ├── baseline/          # prism-v1 渲染器 4 张基线参考帧（跨进程 SHA-256 校验）
│   └── gallery/           # UI Gallery 4 张真实窗口参考帧（clean-room-consumer）
├── tools/
│   ├── run-app.ps1        # 一键构建并运行 gallery / converter 应用（自动抽取 --package）
│   ├── extract-package.ps1 # 从 .sapp 抽取并校验内部 WebAssembly 组件（供 --package）
│   ├── export-baseline.ps1 # 跨进程校验 frame_digest 并导出 baseline PNG
│   ├── check-contrast.ps1 # 自动复核 DESIGN.md §3.2 全部 WCAG 对比度基线
│   ├── show-capture.ps1   # 按 PID 显示隐藏窗口并用 PrintWindow 抓 client 区
│   └── close-window.ps1   # 按 PID 发送 WM_CLOSE，让 runner 干净退出
├── DESIGN.md
├── STEPS.md
└── AGENTS.md
```

## 快速命令

在 `Sico_Prism` 根目录执行（假设 `../sico` 已构建 `sico.exe` 与 `sico-runner.exe`）：

```powershell
# 一键构建并运行 UI Gallery 控件集合演示（也可传 -App converter 或 -BuildOnly）
.\tools\run-app.ps1 -App gallery

# 另开终端抓帧并关闭
.\tools\show-capture.ps1 -ProcessId <runner_pid> -Out .\reference\gallery\gallery-default.png
.\tools\close-window.ps1 -ProcessId <runner_pid>

# 一键导出 prism-v1 基线参考帧（含双进程 SHA-256 确定性比对）
.\tools\export-baseline.ps1

# 从 .sapp 抽取内部组件（run-app.ps1 对 converter 已自动执行）
.\tools\extract-package.ps1 -Sapp .\apps\converter\pkgs\image_codec.sapp -Out "$env:TEMP\image_codec_inner.wasm"

# 自动复核 DESIGN.md 全部 WCAG 对比度基线
.\tools\check-contrast.ps1
```

在 `../sico` 目录执行联动验收：

```powershell
.\tools\verify.ps1 -Scope ui
```

## 关键踩坑记录

1. **窗口默认隐藏且无 OS 标题**：`sico-ui-renderer-d2d` 只 `CreateWindowExW` 不调 `ShowWindow`，标题画在 client 区内。抓帧/关闭必须按 `-ProcessId` 定位并跳过 `"Default IME"`，且必须用 `PrintWindow(PW_CLIENTONLY | PW_RENDERFULLCONTENT)`（旧版 `CopyFromScreen` 已废弃）。
2. **`gallery` 不是 `galaxy`**：演示应用目标是覆盖 `ui@1` 全部控件的 UI Gallery，早期误生成的螺旋星系脚本与产物已清理。**2026-12-15 确认：** `apps/galaxy/galaxy.wasm`（未跟踪遗留文件）已删除，`git ls-files apps/galaxy` 为空、全仓库无代码引用该 wasm，本仓库不再含 galaxy 产物。
3. **跨仓库目录名统一**：仓库目录统一为 `Sico_Prism`（下划线），文档与脚本禁止硬编码个人机器盘符（如 `D:\SorftWare\...`）。
4. **渲染器与合同现状**：`prism-v1` 令牌（`STEP-0716`）和图片等比缩放圆角预览（`STEP-0717`）已在主仓库落地；按钮主/次显式角色、键盘焦点、禁用状态、下拉框文本渲染与 `select` 事件派发仍待按合同补齐。
