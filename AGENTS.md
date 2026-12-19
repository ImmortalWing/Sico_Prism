# Sico Prism 智能体完成要求与验收

本文件是 Sico Prism 执行智能体的完成合同。开始实施前阅读（默认与主仓库 `../sico` 并列放置）：

1. `./DESIGN.md`：设计与首版验收真源。
2. `./STEPS.md`：主干任务顺序、文件位置、命令和预期结果。
3. `../sico/AGENTS.md`：主仓库通用约束。
4. `../sico/.agents/skills/sico-m24-win32-ui/SKILL.md`：原生 UI 平台约束。
5. 涉及主仓库编号、状态或计划时，阅读并遵循 `sico-step-governance`。

## 1. 完成目标

交付可在 Windows x64 上实际运行的 **Sico Prism v1**：Sico 源码经真实 runner 创建真实窗口，以 Prism 令牌渲染格式转换器，并通过组件、事件、确定性、权限和视觉验收。

完成对象包括代码、测试、真实渲染 PNG、冻结语料、证据记录和设计文档。只完成文档、静态页面、手编 Component、`sico check` 或孤立渲染器测试，不构成完整交付。

## 2. 执行要求

- 按 `STEPS.md` 的主干任务顺序推进；每个任务先达到自己的完成标准，再进入下一任务。
- 修改主仓库前运行 `git status --short`，保留既有修改与未跟踪文件。
- 生产代码修改前完成相应 ADR/RFC 受理和 STEP 取号；不得自行预占编号。
- 新行为先写可失败的测试，确认失败原因对应缺失能力，再写最小实现。
- 每次有意修改令牌、布局、文本度量或组件状态后，同时检查布局、命中、帧和事件语料。
- 发现既有无关失败时记录其基线和影响，不顺手修改无关子系统。
- 遇到阻塞时完成其余可验证部分，并报告具体阻塞；是否缩小首版范围由用户决定。
- 未经用户明确要求，不执行 `git commit`、`git push`、发布、安装、授予权限或使用外部凭据。

## 3. 硬性技术边界

- 使用现有 `sico:script/ui@1`、runner 和 `sico-ui-renderer-d2d` 分层；平台能力不得进入编译器共享核。
- 使用 Direct2D + DirectWrite + Win32；完整 `windows` crate 固定为 0.52。
- DIB 固定使用 `BITMAPV5HEADER` + `BI_BITFIELDS` + 显式 BGRA mask。
- 像素格式固定使用 `B8G8R8A8_UNORM` + `PREMULTIPLIED`。
- 持有平台句柄或线程亲和资源的类型必须显式 `!Send` / `!Sync`，并有编译期负约束断言。
- Win32 错误必须类型化传播；不得静默吞错、伪造成功、panic 或以空实现代替功能。
- 非法句柄、错误节点类型、尺寸越界和 limit+1 输入必须在分配或平台副作用前拒绝。
- UI 和文件能力保持 default-deny、显式授权和用户选定路径。
- 帧不得读取系统主题、系统强调色、区域设置、实时 DPI 或时钟来隐式改变输出。
- 令牌版本使用 `prism-v1`；所有哈希变化必须有意生成、目视审查并登记，不得直接覆盖以消除红灯。
- 主/次按钮角色必须显式表达，不得根据文字、位置或句柄编号猜测。
- `internal-fixture` 和 `clean-room-consumer` 证据分别报告，不能互相替代。

## 4. 首版必须交付的内容

### 4.1 视觉与组件

- DESIGN.md 中的 Prism 核心色板、字阶、几何和间距进入唯一冻结令牌来源。
- 窗口、文本、按钮、下拉框、图片预览、进度条使用 Prism v1。
- 主按钮、次按钮、焦点、禁用、处理中、成功和失败状态按已接受合同实现。
- 格式转换器具有标题区、工作区、状态与动作区，主操作唯一且明确。
- 中文、英文、长路径、窄窗口和文本边界经过真实渲染检查。

### 4.2 参考帧

在 `./reference/converter/` 交付并审核：

- `empty.png`
- `ready.png`
- `progress.png`
- `success.png`
- `error.png`
- `narrow-long-path.png`
- `focus.png`
- `dropdown.png`
- `README.md`：记录每张图的窗口尺寸、UI 状态、生成命令、哈希和证据等级。

八张 PNG 必须来自真实 Sico 源码编译后的真实后端，并使用图像读取工具逐张目视检查。图片中不得出现文字重叠、意外裁切、错误换行、通道颠倒、焦点不可见或状态含义不清。

### 4.3 自动化证据

- Prism 令牌单元测试通过。
- 布局和命中语料通过，覆盖全部受影响场景。
- 帧语料通过，同树重复渲染逐字节一致。
- 两个独立进程的同场景帧哈希完全一致。
- 状态变化按合同改变帧或事件，禁止无操作假实现。
- 未知句柄、错误父类型、limit+1、非法图像、无窗口和无授权路径均有测试。
- `ScriptedUi` 与真实后端的 guest 可观察合同一致。
- 真实窗口完成创建、呈现、交互、关闭和幂等销毁。
- 转换器完整流程使用真实源码、真实 runner、真实后端和真实能力边界。

## 5. 验收命令与通过标准

以下命令从主仓库 `../sico` 根目录执行。每项都要记录实际结果，不能用先前日志代替本次执行。

### 5.1 渲染器测试

```powershell
$env:RUSTUP_TOOLCHAIN = '1.100.0-x86_64-pc-windows-gnu'
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d --locked --offline
& "$env:USERPROFILE\.cargo\bin\cargo.exe" clippy -p sico-ui-renderer-d2d --locked --offline --all-targets -- -D warnings
```

通过标准：退出码为 0，测试 `0 failed`，Clippy 无警告。默认忽略用例要逐项说明；承担真实窗口验收的用例必须实际运行并留下真实窗口证据。

### 5.2 跨进程帧确定性

```powershell
& "$env:USERPROFILE\.cargo\bin\cargo.exe" run -p sico-ui-renderer-d2d --example frame_digest --locked --offline
```

在至少两个独立进程中运行并比较同场景输出。通过标准：场景名称、尺寸和 SHA-256 全部一致；证据文件记录本次实际输出和证据主机。

### 5.3 UI 端到端验证

```powershell
.\tools\verify.ps1 -Scope ui
```

通过标准：命令返回 `[PASS]`，全部选定测试通过，输出没有 `ENV_LIMIT`。

> **2026-12-15 更正（依据 `../sico` 提交 `b852f4b`「Prism 解耦」）：** 主仓库已删除 `runner/sico-runner/tests/g6_converter_pilot.rs` 与 `tools/lib/resolve-prism-app-dir.ps1`，并移除 `SICO_PRISM_APP_DIR` 联动。此范围实际只包含 **5 个测试**：`ui_guest_visible`、`ui_frame_determinism`、`ui_click_routing`、`ui_authority`、`ui_source`（`g6_converter_pilot` 已不属于此范围）。转换器验收由本仓库（Prism）自行持有：`.\tools\run-app.ps1` 构建并运行应用，`tools/show-capture.ps1` 抓取 client 区帧；`../sico` 不反向依赖本仓库，也不再通过 `SICO_PRISM_APP_DIR` 加载本仓库路径。

### 5.4 runner 全量验证

```powershell
.\tools\verify.ps1 -Scope runner
```

通过标准：独立 runner workspace 退出码为 0，全部测试 `0 failed`。

### 5.5 核心工作区验证

```powershell
.\tools\verify.ps1 -Scope core
```

通过标准：格式检查、Clippy、workspace 测试和模块边界验证全部通过。

### 5.6 文档与最终差异

主仓库文档或证据发生变化时运行：

```powershell
.\tools\verify.ps1 -Scope docs
git status --short
git diff --check
```

通过标准：文档验证通过，`git diff --check` 无错误；最终报告区分本次改动和既有未提交内容。删除本次产生且交付不需要的临时文件，保留需要引用的验证日志并给出路径。

## 6. 视觉与可访问性验收

- 使用 WCAG 相对亮度公式复核 DESIGN.md 中全部前景/背景组合。
- 既有七组基线应复现为 14.39、5.74、4.99、4.53、6.18、5.94、4.78（两位小数）。
- 新增普通文字组合至少 4.5:1；大号文字和关键图形边界至少 3:1。
- 所有可操作控件具有可见键盘焦点，焦点顺序与视觉顺序一致。
- 禁用控件不可激活；状态信息同时具有文字或图标，不能只靠颜色。
- 八张转换器参考帧全部通过目视检查，哈希只能证明可重复性，不能代替视觉审核。
- 若字体栅格化在不同 Windows 主机上产生不同哈希，重新登记证据主机并保留布局确定性证据。

## 7. 禁止宣称完成的情况

出现以下任一情况时，保持任务未完成并明确报告：

- 必需测试失败、未运行或缺少关键真实窗口证据。
- UI 验证出现 `ENV_LIMIT`，或只运行了夹具后端。
- 参考 PNG 缺失、来自静态设计稿，或尚未目视检查。
- 主/次按钮、焦点、禁用等首版行为只有视觉描述，没有已接受合同和可执行实现。
- 通过删除测试、忽略失败、扩大允许范围或直接改写哈希来制造通过结果。
- 文档声称的能力超过真实源码、runner 和后端的实测结果。
- 仍有可能导致半建树、部分输出、静默权限绕过、窗口资源泄漏或未处理 Win32 错误的路径。

## 8. 最终汇报格式

最终答复必须包含：

1. **完成内容**：按用户可观察行为概括，附关键文件路径。
2. **实测结果**：逐条列出上述验收命令、退出结果、测试数量和日志位置。
3. **运行环境**：Windows 主机、Rust 工具链、渲染后端和令牌版本。
4. **视觉证据**：八张参考 PNG 的位置及目视检查结论。
5. **证据等级**：分别标注 `internal-fixture` 与 `clean-room-consumer`。
6. **残余项**：只列实际存在且已核实的限制或阻塞；没有则写“无已知残余”。
7. **工作区状态**：区分本次文件与既有修改，说明是否留下临时产物。

只有第 4–7 节全部满足，才能将 Sico Prism v1 报告为完成，并把 DESIGN.md 的状态从“设计提案”更新为“Prism v1 已实现”。
