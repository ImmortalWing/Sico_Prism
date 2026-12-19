# Sico Prism — 格式转换器参考帧

本目录收录由真实 Sico 源码 [`apps/converter/converter.sico`](../../apps/converter/converter.sico) 经真实 `sico.exe --profile script-v0` 编译、`sico-runner.exe --grant-ui` 运行、Direct2D/Win32 真实窗口渲染并以 `PrintWindow` 抓取的参考帧（证据等级：`clean-room-consumer`）。

- **窗口尺寸**：512 × 456（96-DPI 逻辑像素；`DESIGN.md §5.2` 规定「参考桌面窗口从 880×560px 起步，最小可用尺寸通过实际内容测量确定」，故按内容测量收窄至最小可容纳尺寸）
- **尺寸来源**：实测渲染帧内容包围盒 x:[23,487] y:[29,425]。宽度 512 为最小值（工作区行内容宽 465px + 左 23 / 右 24 边距 = 512，再窄则工作区右缘被裁切）；高度 456 提供顶 29 / 底 30 平衡边距（内容高 397px，绝对最小高 426px，456 保持约 30px 底部呼吸空间）。
- **令牌版本**：`prism-v1`
- **渲染后端**：`sico-ui-renderer-d2d`（Direct2D + DirectWrite + Win32，`B8G8R8A8_UNORM` / `PREMULTIPLIED`）
- **编译命令退出码**：`tools\run-app.ps1 -App converter -BuildOnly` → 退出码 **0**
- **UI 树**（`DESIGN.md §7`，仅用现有 `sico:script/ui@1`）：

```
window "Sico PNG Converter" 512×456
└── column (root)
    ├── text "Sico PNG Converter"                    # 标题区：应用名
    ├── text "PNG 图片重编码 · 选择源与目标格式 · 令牌 prism-v1"   # 标题区：说明
    ├── row (workspace)                              # 工作区
    │   ├── image_preview 360×240                    #   左：图片预览（空态占位）
    │   └── column (right)                           #   右：格式与输出
    │       ├── text "源格式" → dropdown ["PNG"]       #     源格式（默认首项 PNG）
    │       ├── text "目标格式" → dropdown ["PNG"]     #     目标格式（默认首项 PNG）
    │       └── text "输出位置" → text "未选择"         #     输出位置
    └── column (status & action area)                # 状态与动作区
        ├── text "ready"                             #   状态（全宽左对齐）
        ├── progress 0/1                             #   进度条（全宽 4px 轨道）
        └── row → button "Convert"                   #   主按钮
```

> 说明：`ui@1` 的 `row` 容器将子元素左对齐紧凑排列，没有 spacer 或右对齐原语，因此 `DESIGN.md §7` 的「`开始转换` 主按钮居右」无法用当前界面表面表达（属 M28 布局工作）。本帧按现有表面将状态与进度全宽放置、主按钮置于其下独立行。转换器只有这一个按钮，`ui@1` 按钮无主/次角色参数，主操作唯一且明确（M28 将增加显式角色）。
>
> 下拉框选项只有 `PNG`：已提交的 `image_codec` 核心为 PNG-only（JPEG 属外部重钉门 E2），PNG 是唯一诚实选项，也是默认且唯一显示的首项。`select` 事件在真实宿主表面「声明但不产生」（RFC-0052-A3=A1 收窄），本帧未伪造可交互选择。

## 参考帧清单

| 文件 | 尺寸 | 状态 | PNG SHA-256 | 证据 |
|---|---|---|---|---|
| [`empty.png`](./empty.png) | 512×456 | 启动空状态：空预览占位、源/目标格式 `PNG`、输出位置 `未选择`、状态 `ready`、进度 0/1、主按钮 `Convert` | `0317cac2dc92c7c6f21f0d62a7eb3514751ad6a0793df0cb1319828f59593914` | `clean-room-consumer` |

`empty.png` 在两个独立运行（独立 `sico-runner` 进程）中逐字节一致，两次 SHA-256 均为 `0317cac2dc92c7c6f21f0d62a7eb3514751ad6a0793df0cb1319828f59593914`，帧确定性在证据主机上成立。

## 目视检查结论

`empty.png` 逐张用图像读取工具检查通过：

- 无文字重叠、无意外裁切、无错误换行。
- 通道正确：主按钮 `#007C83` 青色填充、暖纸背景 `#F5F4F0`、石墨标题 `#1D232A`、辅助说明 `#56616C`、1px `#006A70` 深青按钮描边、`#C9CDD0` 控件边框，无 BGRA 颠倒。
- 预览区显示空态占位图标与 `选择图片后在此预览`，6px 圆角与 1px 边框正常。
- 两个下拉框均显示默认首项 `PNG` 与右侧 20px 图标区。
- 状态 `ready` 清晰可读；进度条 4px 轨道（`surface-subtle`）全宽可见；主按钮唯一且明确。
- 中英文混排、文字垂直居中均正常。
- 垂直空间平衡：内容包围盒 y:[29,425]，顶边距 29、底边距 30；水平边距左 23、右 24。`Convert` 按钮底缘 y=425，窗口高 456——旧 560 高窗口下按钮下方约 240px 死区已消除，无伪造 spacer，四周边距基本等分。

## 复现命令

从本仓库根目录（`D:\SorftWare\Sico Prism`），同级主仓库 `D:\SorftWare\sico`。

```powershell
# 1) 编译（退出码 0）
.\tools\run-app.ps1 -App converter -BuildOnly
#    等价于： & ..\sico\target\release\sico.exe build --profile script-v0 `
#              -o .\apps\converter\converter.wasm .\apps\converter\converter.sico

# 2) 提取 image_codec 包内部组件（供 sico-runner --package）。
#    .sapp 是 SAPP 封装，见 crates/sico-package/src/lib.rs::parse_archive：
#    magic 8B + u16 版本 + u32 条目数，每条目 u16 路径长 + u64 内容长 + 路径 + 内容；
#    第 2 条目为 app.component.wasm。本工具逐字段边界检查并按 manifest 声明的
#    SHA-256 校验组件后才落盘（校验失败不写文件）：
.\tools\extract-package.ps1 `
  -Sapp .\apps\converter\pkgs\image_codec.sapp `
  -Out "$env:TEMP\image_codec_inner.wasm"
#    本仓库 apps/converter/pkgs/image_codec.sapp 的 SHA-256：9ba7c2f0e25e3f5e56e040f0c20dc0a35c25913c71e520820dc921eb7093156c。
#    提取结果内部组件 SHA-256：7f3aef6a13100e0fd40745014485e57646a926e8494afb4ce8a8a5f53bab3b82。

# 3) 启动真实窗口（空 stdin；--package 指向提取出的内部组件）
"" | & ..\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 100000000000 `
  --package "$env:TEMP\image_codec_inner.wasm" `
  .\apps\converter\converter.wasm

# 4) 按 PID 抓帧并关闭
.\tools\show-capture.ps1 -ProcessId <pid> -Out .\reference\converter\empty.png
.\tools\close-window.ps1 -ProcessId <pid>
```

> 实际抓帧使用了独立 `Start-Job` 启动 `sico-runner`（`--json --grant-ui --fuel 100000000000 --package <inner> converter.wasm`），`show-capture.ps1` 以 `PrintWindow(PW_CLIENTONLY|PW_RENDERFULLCONTENT)` 抓取客户端区，`close-window.ps1` 发送 `WM_CLOSE`，guest 以 `ui_event.closed` 干净退出（退出码 0，stdout `ready`）。
>
> **2026-12-17 更正：** 此前登记的「`run-app.ps1` 因受限令牌报 `os error 5`」根因判定有误。实测根因为 PowerShell 5.1 `Start-Process -ArgumentList` 未对含空格路径加引号，将 `D:\SorftWare\Sico Prism\...` 拆成两个参数，runner 读取目录失败返回 `os error 5`。现 `run-app.ps1` 已修正逐 token 引号、自动提取 --package、并对仅大小写不同的重复环境变量去重；`.\tools\run-app.ps1 -App converter` 已可一键构建并运行。`empty.png` 冻结帧仍按上节直接 `sico-runner` 路径生成、哈希与证据等级不变（本工具修复不改变像素输出）。

## 一键运行验证（2026-12-17）

用修复后的 `run-app.ps1` 走完整链路（非用于替换冻结 `empty.png`，仅验证工具链）：

```powershell
.\tools\run-app.ps1 -App converter -BuildOnly   # 退出码 0
.\tools\run-app.ps1 -App converter              # 自动抽取包 + --package + 窗口可见
.\tools\show-capture.ps1 -ProcessId <pid> -Out %TEMP%\converter-live.png
.\tools\close-window.ps1 -ProcessId <pid>
.\tools\run-app.ps1 -App gallery                # 回归：880×560 正常
.\tools\run-app.ps1 -App gallery -Mode palette  # 回归：-- 参数透传正常
```

- converter：真实窗口 512×456 创建并渲染，抓帧目视无文字重叠/裁切/通道错误，`close-window.ps1` 干净关闭，guest 退出码 0。
- gallery：880×560 正常渲染与关闭；`-Mode palette` 透传正常。
- `extract-package.ps1`：输出内部组件 SHA-256 `7f3aef6a...` 与 manifest 声明一致；字段边界与 trailing-bytes 校验在解析异常前拒绝。

> 注：一键运行抓帧的 PNG SHA 与冻结 `empty.png` 不同（`e2ed106d...` vs `0317cac2...`），原因是窗口前台化/ClearType 栅格化的抓帧条件差异（解码后逐像素比较有约 2% 抗锯齿差异，尺寸同为 512×456、布局与内容一致）。按 `AGENTS.md` 要求不直接覆盖哈希，冻结帧与其登记证据保持不变；跨进程帧确定性仍由 `frame_digest` 语料保证。

## Blocked 参考帧

以下状态在当前真实可达性下无法在不伪造的前提下到达，故**未生成**对应 PNG。每项登记状态、原因与解除条件。

| 状态 / 文件 | 原因 | 解除条件 |
|---|---|---|
| `ready.png`（已选择图片、等待转换） | CLI runner（`sico-runner`）只接线 `ui@1`、文件能力与纯包，**从不接线 `sico:script/path-picker@1.0.0`**。实测：含 `sico.picker.open` 的组件实例化失败——`Launch("component imports instance sico:script/path-picker@1.0.0, but a matching implementation was not found in the linker")`。真实窗口内无法选择文件，无法到达「已选择图片」。 | 主仓库 runner 增加 picker 后端 CLI 接线（`with_native_picker_backend` + 授权标志），并以真实文件对话框选择；或 M28 交互合同落地后注入。 |
| `progress.png`（转换进行中） | 转换是同步的：`fs.read → decode_png → 重编码`，而重编码立即返回类型化拒绝，不存在稳定的「进行中」状态；且依赖真实文件选择（同上 blocked）。 | 引入异步/可观察的转换进度（M28 动效与事件）且 picker 可接线。 |
| `success.png`（转换成功） | 重编码为**类型化拒绝**：`image_codec.encode_png` 要求 U64 宽高，而纯 v0 无 bytes→U64 读取器、无 I64→U64 转换；`sico.bytes.le_u64` / `sico.u64.from_i64`（RFC-0057）已于 **2026-11-20 撤回**。因此任何路径都不切片像素、不编码、不写盘。 | RFC-0057 重新受理并落地 `sico.bytes.le_u64` + `sico.conv.u64_from_i64`（或等价原语），并接线 picker + `--fs-write-root`。 |
| `error.png`（输入无效/权限拒绝） | 需要真实文件选择一个无效/不可读文件（或拒绝路径），同 `ready.png` blocked（picker 未接线）；`read:`/`decode:` 拒绝只在真实选择后才会出现。 | 同 `ready.png`：picker 可接线后选择无效文件。 |
| `narrow-long-path.png`（窄窗口与长路径） | `ui@1` 窗口尺寸在创建时固定（`window(title,w,h)`），无 resize 原语；长路径状态需真实文件选择。当前表面无法表达窄窗口变体与长路径状态。 | M28 布局/测量工作增加窗口缩放与文本截断能力，且 picker 可接线。 |
| `focus.png`（键盘焦点在主按钮） | 依赖 M28 键盘焦点合同（主仓库 `docs/plans/M28-native-ui-interaction-motion-controls.md`），未批准。 | M28 焦点合同受理并落地可见焦点环与顺序遍历。 |
| `dropdown.png`（下拉框展开与选中） | 依赖 M28 下拉框弹出 `select` 合同，未批准；`select` 事件当前「声明但不产生」（RFC-0052-A3=A1 收窄），本帧不伪造可交互选择。 | M28 下拉弹出与 `select` 合同受理并落地。 |

## 运行环境

- **主机**：Windows x64，证据主机本机（`D:\SorftWare\Sico Prism` 仓库所在机）。
- **Rust 工具链**：`rustc 1.100.0 (0ef1bc386 2026-11-09)`（根 workspace 固定 `1.100.0-x86_64-pc-windows-gnu`）。
- **渲染后端**：`sico-ui-renderer-d2d`（Direct2D + DirectWrite + Win32，`B8G8R8A8_UNORM` / `PREMULTIPLIED`）。
- **编译器**：`D:\SorftWare\sico\target\release\sico.exe`（`sico build --profile script-v0`）。
- **runner**：`D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe`（独立 workspace）。

## 行为改动与类型化拒绝（相对既有 `converter.sico`）

| 改动 | 对类型化拒绝 / fail-closed 的影响 |
|---|---|
| UI 树重排为 §7 标题区→工作区→状态与动作区（512×456；预览 360×240；右列源/目标格式下拉 + 输出位置；状态 + 进度 + `Convert` 主按钮） | `build_tree:` 拒绝保留：每个 `sico.ui.*` 仍为 `Result[U64, Text]`，第一处拒绝向上返回。新增 `set_text(source_format/target_format):`、`set_progress:` 类型化失败状态。 |
| 移除 `sico.picker.open` / `sico.picker.save`（picker 后端未被 CLI runner 接线，实测实例化失败） | 移除 `open:`、`save:`、`cancelled` 分支——这些拒绝在任何 CLI runner 下本就不可达（组件无法实例化）。fail-closed 语义保持：无 trap、无静默回退、无部分写。 |
| 源路径改为宿主脚本参数（`input.arguments[0]`），替代 picker 对话框 | 新增 `source:` 拒绝（无参数时 `no source path: pass a .png path as the first script argument`）。这是真实宿主值通道（同 gallery 视图参数），非伪造。 |
| `fs.read` / `image_codec.decode_png` / 16 字节 LE 头 / 重编码步骤 | `read:`、`decode:` 拒绝保留；重编码**类型化拒绝**逐字保留：`re-encode unsupported: v0 lacks bytes->U64 and I64->U64 cast`。 |
| 事件循环改为直到窗口关闭（`WM_CLOSE` → `ui_event.closed`） | 真实交互会话与真实窗口抓帧路径均干净退出（退出码 0），不再受 8 次空轮询上限约束。 |
| `select` 事件处理保留但声明不产生 | 下拉框仅显示默认首项 `PNG`；未伪造可交互选择。 |

## 实测通过 / 未能验证

- **实测通过**：`sico build`（`--profile script-v0`）退出码 0；`sico-runner --grant-ui --package <inner>` 真实窗口创建（512×456）并渲染；`show-capture.ps1` 抓帧；`close-window.ps1` 干净关闭（guest 退出码 0）；`empty.png` 两次独立运行逐字节一致；目视检查通过。
- **未能验证**：`do_convert` 的 `read:`/`decode:`/重编码拒绝未在运行窗口内实际触发（无真实点击注入路径，且 picker 未接线；`select` 声明不产生）。其类型化拒绝结构保留在源码并成功编译，但未运行到该路径——已在「Blocked 参考帧」逐项登记。
