# Sico Prism 主干实施步骤

**目标：** 将 Sico Prism 落地为版本化原生 UI 设计系统，并以真实 Sico 源码编写的格式转换器（`apps/converter/`）与控件集合演示（`apps/gallery/`）完成视觉与端到端验收。

**硬性约束真源：** 见 [`AGENTS.md`](./AGENTS.md) 与 [`../sico/AGENTS.md`](../sico/AGENTS.md)（本文不重复抄录）。所有路径均以本仓库根目录与同级主仓库 `../sico` 为基准。

---

## 已完成主干基线（主仓库 `../sico` 已合入）

- [x] **基线冻结与 `prism-v1` 令牌落地**（`../sico` `STEP-0716` / `ADR-0020`）：`crates/sico-ui-renderer-d2d/src/tokens.rs` 已切换为 `TOKEN_SET_VERSION = "prism-v1"`，布局、命中、帧语料与 runner `ui_frame_determinism` 已重冻结。
- [x] **图片预览等比缩放与圆角裁剪**（`../sico` `STEP-0717`）：`image_preview` 已实现 6px 圆角裁剪、1px 边框、禁止拉伸居中与空状态占位。
- [x] **参考应用迁移至 Prism 仓库**（`../sico` `STEP-0718`）：`apps/converter/` 已迁入本仓库，`verify.ps1` 与 `g6_converter_pilot` 通过 `SICO_PRISM_APP_DIR`（默认解析 `../Sico_Prism/apps/converter`）联动加载。 **2026-12-15 更正：** `../sico` 提交 `b852f4b`（2026-12-14，Prism 解耦）已删除 `SICO_PRISM_APP_DIR` 联动与 `tools/lib/resolve-prism-app-dir.ps1`，`verify.ps1 -Scope ui` 不再依赖本仓库路径；上述 `SICO_PRISM_APP_DIR` / `g6_converter_pilot` 联动仅作为历史记录保留，转换器运行改为本仓库 `tools/run-app.ps1` + 抓帧（见 [`AGENTS.md`](./AGENTS.md) §5.3）。
- [x] **控件集合演示与视觉打磨**：完成 880×560 `apps/gallery/gallery.sico`（覆盖 `ui@1` 全部 13 函数与 4 套纯 Sico BGRA8 视觉场景），修复渲染器文字垂直居中、主按钮 1px 深青描边、下拉框默认首项显示与 `frame_digest` 退出释放，导出并目视审核 `./reference/baseline/`（4 张）与 `./reference/gallery/`（4 张）参考帧。

---

## 待完成主干任务

### ~~Step 1: 导出并目视审核基础 `prism-v1` 参考帧~~（已完成）

- 已运行 `.\tools\export-baseline.ps1`（`CROSS_PROCESS_FRAME_DIGEST_OK`，退出码 0），4 张 PNG 已导出并完成目视审核，记录于 [`./reference/baseline/README.md`](./reference/baseline/README.md)。

---

### Step 2: 衔接 `../sico` M28 基座能力（交互、动效与扩展控件）

> **2026-12-15 更正：** M28 目前**只在合同起草阶段**（Phase U0）。ADR-0022（交互窗口呈现与可开关动效引擎）、RFC-0064（`wait-event` 与下拉弹出语义）、RFC-0065（组件角色/焦点/禁用/扩展控件）已在 `../sico` 工作树分支 `feat/m28-u0-interactive-presentation-adr-and` 起草（状态均为 **proposed**，owner 批准待定，日期 2026-12-15），**尚未合入主仓库 `../sico` 主干、未获 owner 批准**。故本仓库**不得声称任何交互、动效、角色、焦点或禁用能力已交付**；Step 2 保持 blocked，待 owner 接受 M28 合同且主仓库落地对应能力后再作为完成项推进。

**分工与前提：** 底层非忙等事件等待、交互窗口显示、可开关呈现层动效（120ms–180ms 缓出）、组件显式主/次角色、键盘焦点、禁用状态、下拉框弹出 `select` 与新增基础控件（`text_input`/`checkbox`/`toggle`/`slider`/`card`/`scroll`/`tabs`）统一在主仓库 [`../sico/docs/plans/M28-native-ui-interaction-motion-controls.md`](../sico/docs/plans/M28-native-ui-interaction-motion-controls.md) 按 RFC/ADR 合同落地；本仓库只负责设计参数（`DESIGN.md`）与上层应用集成验证。

**目标文件：**
- `../sico/wit/script-ui-v1/ui.wit`
- `../sico/crates/sico-ui-renderer-d2d/src/{tree,layout,events}.rs` 与 `render/win.rs`
- `../sico/runner/sico-runner/src/ui.rs`
- 对应回归测试：`frame_corpus.rs`、`event_corpus.rs`、`ui_click_routing.rs`、`ui_authority.rs`

**完成标准：**（以下均为 M28 合同要求，**当前 blocked，不得据此声称已交付**）
- 主/次按钮通过显式语义角色区分，禁止按文字/位置猜测。
- 未知句柄、错误节点类型、无授权调用、limit+1 均在副作用前类型化拒绝。
- 键盘焦点可见且顺序与视觉一致；禁用控件不可激活；下拉框渲染选中值并派发 `select`。
- `ScriptedUi` 与真实 Direct2D 后端的 guest 可观察行为完全一致。
- 为每个新状态导出真实 PNG 并目视检查，随后重冻结受影响语料并登记证据主机。

---

### Step 3: 升级格式转换器并产出参考帧

> **2026-12-15 更正（保留历史意图，拆为可执行与阻塞两半）：** 原 Step 3 把「接通 PNG→PNG 重编码并产出八张参考帧」当作单一可交付。经复核，`../sico` 提交 `b852f4b`（2026-12-14，Prism 解耦）已删除 `../sico/runner/sico-runner/tests/g6_converter_pilot.rs`；且 RFC-0057（`sico.bytes.le_u64` / `sico.u64.from_i64`）已于 **2026-11-20** 由 owner 裁定 **withdrawn**（见 [`../sico/docs/ROADMAP.md`](../sico/docs/ROADMAP.md) M24 节 2026-11-29 增补），纯 v0 没有 bytes→U64 读取器、没有 I64→U64 转换，`apps/converter/converter.sico` 的重编码写盘是**类型化拒绝**（非已实现能力）。

**目标文件：**
- `./apps/converter/converter.sico`
- `./reference/converter/`：只产出 (a) 的真实可达参考帧及 `README.md`

**完成标准（(a) 现在可做）：**
- 按 `DESIGN.md §7` 组织「标题区 → 工作区 → 状态与动作区」，主操作唯一。
- 只产出**真实可达**的参考帧：当前 `converter.sico` 为「解码切片 + 重编码类型化拒绝」，`empty`、`ready`、`error`、`narrow-long-path` 等状态可真实到达并导出；`progress`、`success` 依赖重编码接通（见 (b)），`focus`、`dropdown` 依赖 M28 焦点/下拉能力（见 Step 2）——均不可作为当前可交付。
- 每张可达 PNG 来自真实源码编译后的真实后端，逐张目视审核，并在 `reference/converter/README.md` 登记窗口尺寸、状态、生成命令、SHA-256 与 `clean-room-consumer` 证据等级。

**阻塞（(b) 明确记录，不得绕过）：**
- PNG→PNG 重编码与写盘（失败/取消不产部分文件）需要 `bytes→U64` / `I64→U64`（`sico.bytes.le_u64` / `sico.u64.from_i64`）；RFC-0057 已撤回，属**语言决策**：或重提新 RFC 并经 owner 接受，或接受类型化拒绝并改写本步验收。**在此之前不得把 8 张帧写成可交付，也不得把重编码当作已实现能力。**
- JPEG 仍受外部包重钉门 E2 约束，保持类型化拒绝。

**工具链改进（2026-12-17，已实测）：** `tools/run-app.ps1` 现可一键构建并运行 converter（此前只能 `-BuildOnly`）。新增 `tools/extract-package.ps1` 从 `pkgs/image_codec.sapp` 抽取并按 manifest SHA-256 校验内部组件、自动接线 `--package`；修正 PS 5.1 `Start-Process` 对含空格路径未加引号导致的 `os error 5`，并对仅大小写不同的重复环境变量去重。gallery 与 `-Mode` 透传回归通过。此项只修工具链、不改变 `converter.sico` 能力边界或冻结帧哈希，(b) 的语言决策阻塞不变。

---

### Step 4: 对比度、文本与键盘边界验收

> **2026-12-15 实测登记：** `.\tools\check-contrast.ps1` 复跑 **7/7 PASS**（输出 `PRISM_CONTRAST_OK pairs=7`，退出码 0），全部前景/背景组合复现 `DESIGN.md §3.2` 冻结基线：14.39、5.74、4.99、4.53、6.18、5.94、4.78（两位小数）。

**完成标准：**
- 运行 `.\tools\check-contrast.ps1` 自动复核 `DESIGN.md §3.2` 全部前景/背景 WCAG 对比度（复现 14.39、5.74、4.99、4.53、6.18、5.94、4.78；新增普通文字 ≥ 4.5:1，大号文字与关键边界 ≥ 3:1）。**2026-12-15 已登记 7/7 PASS，见上。**
- 在布局/帧语料中覆盖中文、中英混排、空串、64 KiB 上限、limit+1 拒绝、4096px 裁切、长路径与窄窗口，并目视检查导出 PNG。
- 验证键盘焦点遍历、禁用项跳过、下拉选择与幂等关闭 —— **blocked**：依赖 M28 焦点/禁用/下拉 `select` 能力（见 Step 2），M28 合同尚未获 owner 批准（ADR-0022 / RFC-0064 / RFC-0065 为 proposed，未合入主仓库），暂不可计为完成项。

---

### Step 5: 全量验证与状态收口

在 `../sico` 依次运行并记录结果：

```powershell
.\tools\verify.ps1 -Scope ui
.\tools\verify.ps1 -Scope runner
.\tools\verify.ps1 -Scope core
.\tools\verify.ps1 -Scope docs
```

全部通过且无 `ENV_LIMIT`、八张参考 PNG 审核完毕后，再在 `../sico/docs/STATUS.md` 与本仓库 `DESIGN.md` 中将状态更新为「Prism v1 已实现」。
