# PRJ-0001: GUI 格式转换器（Prism 参考应用）

> - 编号：**PRJ-0001**（外部应用项目，独立于 `sico` 语言核心 M/STEP 序列）
> - 证据等级：`clean-room-consumer`
> - 跨仓库入口：`sico` 测试通过 `SICO_PRISM_APP_DIR`（默认自动查找同级 `../Sico_Prism/apps/converter`）加载本目录。 **2026-12-15 更正：** `SICO_PRISM_APP_DIR`、`tools/lib/resolve-prism-app-dir.ps1` 与 `runner/sico-runner/tests/g6_converter_pilot.rs` 均已在 `../sico` 提交 `b852f4b`（2026-12-14，Prism 解耦）删除，`verify.ps1 -Scope ui` 不再经本仓库路径加载。本仓库所在目录为 `D:\SorftWare\Sico Prism`，同级主仓库为 `D:\SorftWare\sico`。

## 文件

| 文件 | 说明 |
|---|---|
| `converter.sico` | 真实 Sico 源码：`interface ImageCodec version 1` + `use pkg image_codec version 1` + `sico.ui.*` / `sico.fs.read` / 宿主脚本参数 `input.arguments[0]` 作为源路径。 **2026-12-15 更正：** 不再依赖 `sico.picker.*` —— CLI runner 不接线 `sico:script/path-picker@1.0.0`，含 `sico.picker.*` 的组件无法实例化（见下）。 |
| `sico-lock.json` | `image_codec` v1 包锁 |
| `pkgs/image_codec.sapp` | 已打包并 dev-signed 的 `image_codec` v1 二进制（195,389 B，当前为 PNG-only 核心） |

## 当前实测状态（以源码与测试为准）

> **2026-12-15 更正（应用已重排至 `DESIGN.md §7`，来源通道改为宿主脚本参数）：** 此前「已接通链路：`picker.open → fs.read → image_codec.decode_png → 解析 16 字节 LE 宽高头 → typed status 反馈`」的描述作废。经复核，`sico.picker.open`/`save` 的拒绝在任何 CLI runner 下都不可达 —— CLI runner（`sico-runner`）只接线 `ui@1`、文件能力与纯包，**从不接线** `sico:script/path-picker@1.0.0`；含 `sico.picker.*` 的组件实例化失败（`Launch("component imports instance sico:script/path-picker@1.0.0, but a matching implementation was not found in the linker")`）。因此重排后的 `converter.sico` 完全移除 `sico.picker.*`，源路径改为宿主脚本参数 `input.arguments[0]`，并新增类型化 `source:` 拒绝（无参数时 `no source path: pass a .png path as the first script argument`）。

- **已接通链路**：宿主脚本参数源路径（`input.arguments[0]`）→ `sico.fs.read` → `image_codec.decode_png` → 解析 16 字节 LE 宽高头 → typed status 反馈，全路径 fail-closed（无 trap、无静默回退、无部分写文件）。
- **重编码现状**：当前 `converter.sico` 仍为解码切片（用 `sico.bytes.at` + `I64.shl`/`I64.bit_or` 读宽高，重编码返回逐字类型化拒绝 `re-encode unsupported: v0 lacks bytes->U64 and I64->U64 cast`，未写输出文件）。 **2026-12-15 更正：** `sico.bytes.le_u64` / `sico.u64.from_i64`（RFC-0057）已于 **2026-11-20** 由 owner 裁定 **withdrawn**，主仓库并未在 `STEP-0637` 落地这些原语；纯 v0 无 bytes→U64 读取器、无 I64→U64 转换。后续升级须或重提 RFC 并经 owner 接受，或接受类型化拒绝并改写验收（见 [`STEPS.md`](../../STEPS.md) Step 3 (b)）。
- **事件循环**：运行至窗口关闭（`WM_CLOSE` → `ui_event.closed`），不再受 8 次空轮询上限约束。
- **JPEG↔PNG 残余**：已提交的 `image_codec.sapp` 为 PNG-only 核心；含 JPEG 的核心包重钉属外部发布门（E2）。

## 参考帧

真实可达参考帧见 [`../../reference/converter/README.md`](../../reference/converter/README.md)：当前仅 `empty.png`（512×456，SHA-256 `0317cac2dc92c7c6f21f0d62a7eb3514751ad6a0793df0cb1319828f59593914`，两次独立进程逐字节一致）真实生成并经目视审核；其余 7 帧（`ready`/`progress`/`success`/`error`/`narrow-long-path`/`focus`/`dropdown`）在 `reference/converter/README.md` 中逐项登记为 **blocked**（原因与解除条件见该文件），**不作为已交付帧**。本 README 不再将八张帧表述为已交付。

## 验证命令

从同级 `../sico` 目录运行 `-Scope ui`（现为 5 个测试：`ui_guest_visible`、`ui_frame_determinism`、`ui_click_routing`、`ui_authority`、`ui_source`）：

```powershell
.\tools\verify.ps1 -Scope ui
```

> **2026-12-15 更正：** 此前的 `.\tools\verify.ps1 -Scope ui -Filter g6_converter_pilot` 已失效 —— `g6_converter_pilot` 随 `b852f4b` 从主仓库删除，`-Filter` 不再匹配任何测试。转换器验收由本仓库自持（`reference/converter/` 抓帧，见上），不依赖该测试。

或单独构建本应用源码：

```powershell
& ..\sico\target\release\sico.exe build --profile script-v0 `
  --output .\apps\converter\converter.wasm .\apps\converter\converter.sico
```

## 一键运行（`tools/run-app.ps1`，2026-12-17 已接通）

`tools/run-app.ps1 -App converter` 现在可直接构建并运行本应用（不再需要手工走 `reference/converter/README.md` 的直接 `sico-runner` 复现路径）。此前登记的两个工具链缺口均已解除：

1. **`--package` 自动接线**：`run-app.ps1` 检测 `apps/converter/pkgs/*.sapp`，调用 `tools/extract-package.ps1` 提取并校验内部 `app.component.wasm`（SHA-256 对照 `manifest.json`），写入 `%TEMP%` 后以 `--package` 传给 runner。gallery 无包，此路径自动跳过。
2. **启动失败根因已修正**：此前 `os error 5`（`拒绝访问`）并非 stdin 重定向或受限令牌，而是 PowerShell 5.1 的 `Start-Process -ArgumentList` 未对含空格路径加引号，把 `D:\SorftWare\Sico Prism\...` 拆成两个参数，runner 试图读取目录所致。现改为逐 token 显式加引号后拼成单一命令行字符串。同时对本机 `HTTPS_PROXY`/`https_proxy` 这类仅大小写不同的重复环境变量去重，规避 PS 5.1 `Start-Process` 的字典键冲突异常。

**实测（2026-12-17）**：`-App converter -BuildOnly` 退出码 0；`-App converter` 真实窗口 512×456 创建并渲染，`show-capture.ps1` 抓帧、`close-window.ps1` 干净关闭；`-App gallery` 与 `-Mode palette` 透传回归通过。详见 [`../../reference/converter/README.md`](../../reference/converter/README.md) §一键运行验证。
