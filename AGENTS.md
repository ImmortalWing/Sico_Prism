# Sico Prism 执行与验收约束

按需阅读：涉及设计参数/令牌读 `DESIGN.md`，涉及阶段状态/验收项读 `STEPS.md`，涉及主仓规则读 `../sico/AGENTS.md`，涉及 Direct2D/Win32 后端或 UI 测试读 `sico-m24-win32-ui`。首次修改某仓库前运行 `git status --short`，保留既有改动；未经明确要求不 commit/push/发布/安装/授予宿主或外部权限。

## 目标

交付 Windows x64 上由真实 Sico 源码、runner 和 Direct2D 后端运行的 Prism v1 转换器，以及组件、事件、权限、确定性、视觉证据。文档、静态页面、手编组件或 `sico check` 单独通过不构成完成。

## 技术边界

- `sico` 提供编译器/runner/UI 基座；Prism 提供设计参数、应用和验收。禁止主仓库反向依赖 Prism。
- Direct2D/DirectWrite/Win32，`windows` crate 0.52；平台 unsafe、`!Send/!Sync`、BGRA/DIB 规则遵循主仓库 UI 技能。
- 非法句柄、错误类型、尺寸和 limit+1 在分配/OS 副作用前类型化拒绝；权限默认拒绝。
- 离线帧不读系统主题、实时 DPI、区域或时钟；focus/popup 属宿主呈现层。
- 当前令牌 `prism-v1.1`；角色必须显式，不能按文字/位置/句柄猜测。
- 哈希变化必须有合同依据、真实输出和目视审核。`internal-fixture` 与 `clean-room-consumer` 分开报告。
- 新行为先写失败测试；无关既有失败只登记，不顺手扩 scope。

## 完成条件（Prism v1 完整交付验收门）

1. converter/gallery 的 ui@1.1 迁移和受影响布局/命中/帧/事件语料通过。
2. 转换器完整 PNG 流程使用真实源码、包、runner、后端和能力边界；九类 fail-closed 用例通过。
3. `reference/converter/` 八张 PNG 和 README 齐全：empty/ready/progress/success/error/narrow-long-path/focus/dropdown。
4. 前六张有离线确定性证据；focus/dropdown 有固定 DPI、关闭动效、两次一致交互抓帧。
5. 每张 PNG 经图像读取目视检查，无重叠、意外裁切、错误换行、通道颠倒、焦点不可见或状态不清。
6. README 记录尺寸、状态、生成命令、SHA-256、证据主机、DPI、工具链和二进制身份。
7. 本次改动相关验证全部通过且无 `ENV_LIMIT`；无关既有失败与外部依赖按上文登记。

## 验证（全量验收矩阵；日常窄改动仅跑受影响范围）

主仓库运行：

```powershell
.\tools\verify.ps1 -Scope ui
.\tools\verify.ps1 -Scope runner
.\tools\verify.ps1 -Scope core
.\tools\verify.ps1 -Scope docs
.\tools\verify.ps1 -Scope match
```

Prism 运行：

```powershell
.\tools\test-run-app.ps1
.\tools\test-capture-tools.ps1
.\tools\test-converter.ps1
.\tools\verify-converter.ps1
.\tools\check-token-parity.ps1
.\tools\check-contrast.ps1
```

`-Scope ui` 只含主仓库五套基础测试；`verify-converter.ps1` 单列为 `clean-room-consumer`，不冒充其子项。本地验证脚本使用隔离/临时夹具，无外部发布或凭据副作用；可在任务范围内直接运行、修复本次改动引入的失败并重跑受影响测试，无需逐步请求确认。

## 最终报告

列出用户可观察交付、实际命令/测试数/日志、Windows/工具链/令牌版本、八帧目视结论、证据等级、残余和两仓库工作区状态。缺真实窗口、必需测试、八帧或目视审核时保持未完成；不得删除测试、忽略失败或改写哈希制造通过。
