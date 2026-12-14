# Sico Prism

**Sico Prism**（简称 **Prism**）是 Sico 原生桌面 UI 的视觉语言与组件设计体系，以及
配套的**可运行演示与证据仓库**。产品隐喻：结构化代码进入，层次分明的原生界面呈出。
标语：**Code in. Interface out.**（让代码，清晰成面。）

本仓库与主仓库 `D:\SorftWare\sico` 是**独立仓库**。`sico` 提供语言、编译器
（`sico.exe`）、runner（`sico-runner.exe`）与 Direct2D 渲染器；Prism 只在其上
**构建演示、产参考帧与写文档**，不改动 `sico` 的任何源码或产物。

- 设计真源：[`DESIGN.md`](./DESIGN.md)（令牌、布局、状态、验收）
- 任务顺序与命令：[`STEPS.md`](./STEPS.md)
- 完成合同与硬约束：[`AGENTS.md`](./AGENTS.md)

## 目录结构

```
Sico Prism/
├── apps/
│   ├── galaxy/        # 星系演示（本仓库自带，见下）
│   └── converter/     # GUI 格式转换器参考应用（由另一执行流负责）
├── reference/
│   └── galaxy/        # 星系参考帧 PNG + README（真实窗口截图证据）
├── tools/
│   ├── gen_galaxy.js  # 生成 apps/galaxy/galaxy.sico（含 --selfcheck）
│   ├── show-capture.ps1 # 显示并抓取 runner 窗口 client 区（PrintWindow）
│   ├── close-window.ps1 # 向 runner 窗口发 WM_CLOSE
│   └── capture-window.ps1 # 旧版 CopyFromScreen 抓帧（保留作参考）
├── DESIGN.md / STEPS.md / AGENTS.md
└── .gitignore
```

## 运行 galaxy 演示

依赖（**只读**使用）：`D:\SorftWare\sico\target\release\sico.exe`（构建）、
`D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe`（运行）。

```powershell
# 1. 构建（script-v0 档案）
Remove-Item "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" -ErrorAction SilentlyContinue
& D:\SorftWare\sico\target\release\sico.exe build --profile script-v0 `
  -o "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" `
  "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.sico"

# 2. 真实窗口 + seed 7
& D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 `
  "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm"

# seed 42：在 -- 后加 -- alt；无窗口自检：-- headless
```

星系位图由 `tools/gen_galaxy.js` 生成源码（`apps/galaxy/galaxy.sico`）：
32 亮度级 × 3 色相 + 2 星点的调色板（98 项）、连续有理核球、二次旋臂剖面、
4×4 Bayer 有序抖动、稀疏星场、修正过的八分 atan2。全部为 v0 整数算术
（无浮点/三角/位运算符，走 `I64.checked_*`/`bit_*` 内建）。

## 生成参考帧

```powershell
# 显示并抓取 client 区（只改变窗口可见性 + PrintWindow 复制，不渲染）
powershell -NoProfile -ExecutionPolicy Bypass -File `
  "D:\SorftWare\Sico Prism\tools\show-capture.ps1" `
  -ProcessId <runner_pid> -Out "D:\SorftWare\Sico Prism\reference\galaxy\galaxy-default.png"

# 关闭窗口，runner 干净退出
powershell -NoProfile -ExecutionPolicy Bypass -File `
  "D:\SorftWare\Sico Prism\tools\close-window.ps1" -ProcessId <runner_pid>
```

参考帧（`reference/galaxy/`）是 **880×560** 的 client 区截图，其中 480×300 为星系
canvas。每张帧的生成命令、SHA-256、证据等级（`runtime-verified real-window
screenshot`）、像素级自检指标与目视结论记录在 `reference/galaxy/README.md`。

## 演示与证据的关系

- **运行演示**：真实 runner 以 `--grant-ui` 创建真实 OS 窗口，`sico.ui.draw_image`
  渲染程序生成的位图。窗口默认不可见且 OS 标题为空（渲染器不调 `ShowWindow`），
  截图由 `tools/show-capture.ps1` 完成。
- **证据分级**：`reference/` 下的 PNG 均为**真实窗口截图**（`runtime-verified
  real-window screenshot`），不是静态设计稿或孤立渲染器帧。`internal-fixture` 与
  `clean-room-consumer` 的自动化证据由 `apps/converter` 与主仓库按合同另行提供。
