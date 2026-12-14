# Sico Prism Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将 Sico Prism 从视觉提案落地为版本化原生 UI 设计系统，并用真实 Sico 格式转换器验证完整体验。

**Architecture:** 保留 `sico:script/ui@1`、runner 授权层和 Win32/Direct2D 后端分层。Prism 首先替换冻结令牌并重冻结布局与帧语料，随后按已接受的合同补充组件语义、输入状态和参考界面；所有视觉结论以真实渲染 PNG 与可执行测试为证据。

**Tech Stack:** Sico、Rust、Win32、Direct2D、DirectWrite、完整 `windows` crate 0.52、PowerShell、Cargo、现有 runner UI e2e。

**计划状态：** 设计执行提案；开始修改主仓库前，先按 `sico-step-governance` 完成取号和合同受理。本文不预占官方 ADR、RFC 或 STEP 编号。

## Global Constraints

- 根 workspace 工具链使用 `1.100.0-x86_64-pc-windows-gnu`；`runner/sico-runner` 是独立 Cargo workspace。
- Windows 绑定使用完整 `windows` crate 0.52，继续使用预编译 import lib。
- DIB 使用 `BITMAPV5HEADER` + `BI_BITFIELDS` + 显式 BGRA mask；像素格式使用 `B8G8R8A8_UNORM` + `PREMULTIPLIED`。
- 平台句柄和线程亲和资源显式标记 `!Send` / `!Sync`，并保留编译期负约束断言。
- Win32 API 失败必须传播为类型化错误；`BeginPaint` 失败时不调用 `EndPaint`，销毁失败时保留仍被 `GWLP_USERDATA` 引用的状态。
- UI 能力保持版本化、声明式、default-deny；文件访问继续使用用户选定路径与既有最小权限能力。
- 新令牌不得从系统主题、区域设置、实时 DPI、时钟或系统强调色隐式派生。
- 令牌变化使用 `prism-v1`，同步更新布局语料、帧语料、证据文件和相关注释。
- 帧哈希只在指定证据主机上冻结；更换 Windows 栅格化环境时重新登记证据主机。
- `internal-fixture` 与 `clean-room-consumer` 证据分别记录。
- 所有布局、截断、换行、对齐和事件改动都要导出真实 PNG 并目视检查。
- 未经用户明确要求，不执行 `git commit`、`git push`、发布、安装或权限授予。

## File Structure

| 路径 | 责任 |
|---|---|
| `D:/SorftWare/Sico Prism/DESIGN.md` | 品牌、视觉令牌、组件、动效与验收真源 |
| `D:/SorftWare/Sico Prism/STEPS.md` | 实施顺序、命令和完成标准 |
| `D:/SorftWare/Sico Prism/reference/` | 经目视审核的参考 PNG 与对应说明 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/tokens.rs` | Prism 冻结令牌及令牌单元测试 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/layout.rs` | 共享布局与命中测试所用的令牌代理 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/render/win.rs` | Direct2D/DirectWrite 实际绘制 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/shell/win.rs` | Win32 窗口、消息和线程亲和约束 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/windowed.rs` | 离屏树与窗口壳的安全组装 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/examples/frame_digest.rs` | 帧哈希与原始 BGRA 帧导出 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/examples/layout_digest.rs` | 布局与命中摘要重取工具 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/layout_corpus.rs` | 冻结布局和命中语料 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/frame_corpus.rs` | 冻结帧、重复渲染与拒绝语料 |
| `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/event_corpus.rs` | 输入与窗口事件回归语料 |
| `D:/SorftWare/sico/docs/evidence/m24/ui-frame-corpus.json` | 令牌版本、证据主机和帧哈希证据 |
| `D:/SorftWare/sico/wit/script-ui-v1/ui.wit` | guest 可见组件与事件合同；仅在合同受理后修改 |
| `D:/SorftWare/sico/runner/sico-runner/src/ui.rs` | 生产 UI provider 与类型化错误折叠 |
| `D:/SorftWare/sico/runner/sico-runner/tests/ui_source.rs` | 真实源码、真实后端和真实窗口证据 |
| `D:/SorftWare/sico/runner/sico-runner/tests/g6_converter_pilot.rs` | 格式转换器端到端证据 |
| `D:/SorftWare/Sico Prism/apps/converter/converter.sico` | Prism 首个 clean-room consumer 参考应用 |

---

### Task 1: 冻结基线并完成合同受理

**Files:**
- Read: `D:/SorftWare/sico/docs/adr/ADR-0018-native-renderer-fluent-subset-v0.md`
- Read: `D:/SorftWare/sico/docs/rfc/RFC-0052-native-ui-source-binding-v0.md`
- Read: `D:/SorftWare/sico/docs/plans/M24-vision-closure-gui-application-pilot.md`
- Read: `D:/SorftWare/sico/docs/STATUS.md`
- Modify: 由治理流程分配的 ADR、RFC 修订和 STEP 文件

**Interfaces:**
- Consumes: 当前 `fluent-subset-v0`、`ui@1` 和冻结语料。
- Produces: 经受理的 `prism-v1` 令牌变更，以及组件角色、焦点、禁用和动画各自的合同归属。

- [ ] **Step 1: 记录工作区既有状态**

```powershell
Set-Location D:\SorftWare\sico
git status --short
```

预期：保留所有既有修改和未跟踪文件；执行记录中区分 Prism 改动与既有内容。

- [ ] **Step 2: 运行现有 UI 验证，建立可比较基线**

```powershell
Set-Location D:\SorftWare\sico
.\tools\verify.ps1 -Scope ui
```

预期：命令返回 `[PASS]`。若出现失败或 `ENV_LIMIT`，先登记基线环境和具体失败，不把它写成 Prism 回归。

- [ ] **Step 3: 运行渲染器基线测试**

```powershell
Set-Location D:\SorftWare\sico
$env:RUSTUP_TOOLCHAIN = '1.100.0-x86_64-pc-windows-gnu'
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d --locked --offline
```

预期：布局、帧、事件、窗口和拒绝测试通过；默认忽略的真实窗口用例按测试输出单独登记。

- [ ] **Step 4: 完成治理与合同审查**

使用 `sico-step-governance` 分配编号，明确：

- `fluent-subset-v0` 到 `prism-v1` 的版本关系。
- 色彩、字阶和几何变化的帧重冻结授权。
- 主/次按钮的显式角色表达方式。
- 焦点、禁用、悬停和减少动态效果分别由 UI 树、事件还是宿主状态承载。
- 动画不进入现有纯函数帧合同；若未来加入，使用独立且可关闭的合同。

完成标准：相关 ADR/RFC 被接受后再修改生产代码；未受理的项目保留为设计目标。

---

### Task 2: 用测试冻结 Prism v1 令牌

**Files:**
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/tokens.rs`
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/Cargo.toml`
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/lib.rs`

**Interfaces:**
- Consumes: `crate::tokens::{color, geometry, typography, TextRole}`。
- Produces: `TOKEN_SET_VERSION = "prism-v1"` 及 DESIGN.md 中的颜色、字阶和几何常量。

- [ ] **Step 1: 在 `tokens.rs` 添加先失败的单元测试**

```rust
#[cfg(test)]
mod tests {
    use super::{TOKEN_SET_VERSION, color, geometry, typography};

    #[test]
    fn prism_v1_tokens_are_frozen() {
        assert_eq!(TOKEN_SET_VERSION, "prism-v1");
        assert_eq!(color::ACCENT, 0x0000_7C83);
        assert_eq!(color::BACKGROUND, 0x00F5_F4F0);
        assert_eq!(color::TEXT_PRIMARY, 0x001D_232A);
        assert_eq!(color::TEXT_SECONDARY, 0x0056_616C);
        assert_eq!(color::SUCCESS, 0x0023_7A57);
        assert_eq!(geometry::WINDOW_PADDING, 24.0);
        assert_eq!(geometry::MIN_BUTTON_WIDTH, 80.0);
        assert_eq!(typography::TITLE_SIZE, 24.0);
        assert_eq!(typography::BODY_LINE_HEIGHT, 22.0);
    }
}
```

- [ ] **Step 2: 运行测试并确认它因旧令牌失败**

```powershell
Set-Location D:\SorftWare\sico
$env:RUSTUP_TOOLCHAIN = '1.100.0-x86_64-pc-windows-gnu'
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d prism_v1_tokens_are_frozen --offline
```

预期：测试失败，当前值为 `fluent-subset-v0`；新增的 `color::SUCCESS` 尚未定义。

- [ ] **Step 3: 写入完整 Prism v1 常量值**

在 `tokens.rs` 中应用以下值，保留现有 `0xRRGGBB` 表示和 `to_color_f` 接口：

```rust
pub const TOKEN_SET_VERSION: &str = "prism-v1";

pub mod color {
    pub const ACCENT: u32 = 0x0000_7C83;
    pub const ACCENT_BORDER: u32 = 0x0000_6A70;
    pub const ACCENT_PRESSED: u32 = 0x0000_585E;
    pub const ACCENT_HIGHLIGHT: u32 = 0x0018_B7B0;
    pub const BACKGROUND: u32 = 0x00F5_F4F0;
    pub const SURFACE: u32 = 0x00FF_FFFF;
    pub const SURFACE_SUBTLE: u32 = 0x00EC_EBE6;
    pub const CONTROL_FILL: u32 = 0x00FF_FFFF;
    pub const CONTROL_BORDER: u32 = 0x00C9_CDD0;
    pub const TEXT_PRIMARY: u32 = 0x001D_232A;
    pub const TEXT_SECONDARY: u32 = 0x0056_616C;
    pub const TEXT_ON_ACCENT: u32 = 0x00FF_FFFF;
    pub const PROGRESS_TRACK: u32 = 0x00EC_EBE6;
    pub const IMAGE_PLACEHOLDER: u32 = 0x00EC_EBE6;
    pub const WARNING: u32 = 0x008A_4B00;
    pub const ERROR: u32 = 0x00B3_261E;
    pub const SUCCESS: u32 = 0x0023_7A57;
}

pub mod geometry {
    pub const CORNER_RADIUS: f32 = 4.0;
    pub const BORDER_WIDTH: f32 = 1.0;
    pub const CONTROL_HEIGHT: f32 = 32.0;
    pub const CONTROL_PADDING_H: f32 = 12.0;
    pub const CONTROL_PADDING_V: f32 = 6.0;
    pub const SPACING: f32 = 12.0;
    pub const WINDOW_PADDING: f32 = 24.0;
    pub const PROGRESS_HEIGHT: f32 = 4.0;
    pub const PROGRESS_RADIUS: f32 = 2.0;
    pub const MIN_BUTTON_WIDTH: f32 = 80.0;
    pub const DROPDOWN_CHEVRON_WIDTH: f32 = 20.0;
    pub const DROPDOWN_CHEVRON_STROKE: f32 = 1.5;
    pub const TEXT_MAX_WIDTH: f32 = 4096.0;
}

pub mod typography {
    pub const FONT_FAMILY: &str = "Segoe UI Variable";
    pub const LOCALE: &str = "en-us";
    pub const CAPTION_SIZE: f32 = 12.0;
    pub const BODY_SIZE: f32 = 14.0;
    pub const SUBTITLE_SIZE: f32 = 18.0;
    pub const TITLE_SIZE: f32 = 24.0;
    pub const CAPTION_LINE_HEIGHT: f32 = 18.0;
    pub const BODY_LINE_HEIGHT: f32 = 22.0;
    pub const SUBTITLE_LINE_HEIGHT: f32 = 26.0;
    pub const TITLE_LINE_HEIGHT: f32 = 32.0;
}
```

同步更新 `tokens.rs`、`lib.rs` 和 `Cargo.toml` 中仍描述 Fluent-subset 的文字。公开节点和渲染函数签名保持不变。

- [ ] **Step 4: 重跑令牌测试和格式检查**

```powershell
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d prism_v1_tokens_are_frozen --offline
& "$env:USERPROFILE\.cargo\bin\cargo.exe" fmt -p sico-ui-renderer-d2d -- --check
```

预期：令牌测试通过，格式检查通过。布局与帧语料在此阶段允许因预期视觉变化失败，由 Task 4 重新冻结。

---

### Task 3: 导出真实帧并完成第一轮视觉审查

**Files:**
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/examples/frame_digest.rs`
- Create: `D:/SorftWare/Sico Prism/reference/baseline/empty-200x120.png`
- Create: `D:/SorftWare/Sico Prism/reference/baseline/text-320x160.png`
- Create: `D:/SorftWare/Sico Prism/reference/baseline/controls-360x280.png`
- Create: `D:/SorftWare/Sico Prism/reference/baseline/row-320x120.png`

**Interfaces:**
- Consumes: `D2dUiBackend::render_frame() -> Result<Frame, UiBackendError>` 和 `Frame::pixels()`。
- Produces: 四个 SHA-256 摘要、四个原始 BGRA 文件和四个可目视检查的 PNG。

- [ ] **Step 1: 扩展 `frame_digest.rs`，保留摘要输出并写出 BGRA**

加入导入：

```rust
use std::{fs, path::PathBuf};
```

将 `main` 替换为：

```rust
fn main() {
    let scenes: [(&str, SceneFn); 4] = [
        ("empty", scene_empty),
        ("text", scene_text),
        ("controls", scene_controls),
        ("row", scene_row),
    ];
    let output_dir = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../../target/prism-v1");
    fs::create_dir_all(&output_dir).expect("create frame output directory");

    for (name, build) in scenes {
        let backend = D2dUiBackend::new().expect("backend");
        build(&backend).expect("scene");
        let frame = backend.render_frame().expect("frame");
        println!(
            "{name} {}x{} {}",
            frame.width(),
            frame.height(),
            frame.sha256()
        );
        let path = output_dir.join(format!(
            "{name}-{}x{}.bgra",
            frame.width(),
            frame.height()
        ));
        fs::write(path, frame.pixels()).expect("write BGRA frame");
    }
}
```

把 `scene_text` 中的 `Fluent-subset renderer` 改为 `Sico Prism renderer`；`tests/frame_corpus.rs` 中相同场景也使用此文字，保证摘要工具和测试语料一致。

- [ ] **Step 2: 生成原始帧**

```powershell
Set-Location D:\SorftWare\sico
& "$env:USERPROFILE\.cargo\bin\cargo.exe" run -p sico-ui-renderer-d2d --example frame_digest --locked --offline
```

预期：输出四个场景的尺寸和 SHA-256，并在 `target/prism-v1/` 生成四个 `.bgra` 文件。

- [ ] **Step 3: 使用 Windows 自带 System.Drawing 转为 PNG**

```powershell
Add-Type -AssemblyName System.Drawing
$source = 'D:\SorftWare\sico\target\prism-v1'
$destination = 'D:\SorftWare\Sico Prism\reference\baseline'
New-Item -ItemType Directory -Force -Path $destination | Out-Null
Get-ChildItem -LiteralPath $source -Filter '*.bgra' | ForEach-Object {
    if ($_.BaseName -notmatch '^(.*)-(\d+)x(\d+)$') { throw "Unexpected frame name: $($_.Name)" }
    $width = [int]$Matches[2]
    $height = [int]$Matches[3]
    $bytes = [IO.File]::ReadAllBytes($_.FullName)
    if ($bytes.Length -ne $width * $height * 4) { throw "Unexpected frame length: $($_.Name)" }
    $bitmap = [Drawing.Bitmap]::new($width, $height, [Drawing.Imaging.PixelFormat]::Format32bppPArgb)
    $rectangle = [Drawing.Rectangle]::new(0, 0, $width, $height)
    $data = $bitmap.LockBits($rectangle, [Drawing.Imaging.ImageLockMode]::WriteOnly, $bitmap.PixelFormat)
    try {
        [Runtime.InteropServices.Marshal]::Copy($bytes, 0, $data.Scan0, $bytes.Length)
    } finally {
        $bitmap.UnlockBits($data)
    }
    try {
        $target = Join-Path $destination ($_.BaseName + '.png')
        $bitmap.Save($target, [Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $bitmap.Dispose()
    }
}
```

预期：目标目录出现四个 PNG，文件尺寸与对应场景一致。

- [ ] **Step 4: 逐张目视检查**

使用图像读取工具打开四个 PNG，检查：

- 背景为暖灰白，主强调色为 Prism 青。
- 文字没有裁切、重叠或异常换行。
- 按钮、下拉框、进度条和图片预览边界清晰。
- 24px 窗口内边距与 12px 控件间距一致。
- 图片颜色方向正确，没有 BGRA/RGBA 通道颠倒。

完成标准：四张图都通过目视检查；任何问题先修正绘制或令牌，再重新生成整组图片。

---

### Task 4: 重冻结布局、命中和帧语料

**Files:**
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/layout_corpus.rs`
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/frame_corpus.rs`
- Modify: `D:/SorftWare/sico/docs/evidence/m24/ui-frame-corpus.json`

**Interfaces:**
- Consumes: `layout::corpus::scenes()`、`Layout::digest()`、`Layout::hit_digest()`、`Frame::sha256()`。
- Produces: 与 `prism-v1` 对应的布局、命中和帧哈希，以及证据主机记录。

- [ ] **Step 1: 运行布局测试并确认变化范围**

```powershell
Set-Location D:\SorftWare\sico
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d --test layout_corpus --locked --offline
```

预期：受几何和字阶影响的摘要发生变化；检查变化仅来自本任务的令牌与场景文本修改。

- [ ] **Step 2: 重取并更新布局与命中摘要**

```powershell
& "$env:USERPROFILE\.cargo\bin\cargo.exe" run -p sico-ui-renderer-d2d --example layout_digest --locked --offline
```

按输出的场景顺序更新 `layout_corpus.rs` 的 `CORPUS`。再次运行 Step 1，预期全部通过。

- [ ] **Step 3: 重取并更新帧摘要**

```powershell
& "$env:USERPROFILE\.cargo\bin\cargo.exe" run -p sico-ui-renderer-d2d --example frame_digest --locked --offline
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d --test frame_corpus --locked --offline
```

第一次帧测试应指出旧摘要变化。把 `frame_digest` 输出写入 `frame_corpus.rs` 的 `CORPUS` 后重跑，预期全部通过。

- [ ] **Step 4: 验证跨进程确定性**

```powershell
$first = & "$env:USERPROFILE\.cargo\bin\cargo.exe" run -p sico-ui-renderer-d2d --example frame_digest --locked --offline 2>$null
$second = & "$env:USERPROFILE\.cargo\bin\cargo.exe" run -p sico-ui-renderer-d2d --example frame_digest --locked --offline 2>$null
if (Compare-Object $first $second) { throw 'Frame digests differ across processes' }
$first
```

预期：`Compare-Object` 无差异，四个摘要跨两个进程完全一致。

- [ ] **Step 5: 更新证据文件和注释**

在 `ui-frame-corpus.json` 中登记：

- `token-set` 为 `prism-v1`。
- 实际 Windows 主机和 Rust 工具链。
- 四个新哈希。
- 本次重冻结原因和已接受的合同编号。
- DirectWrite 证据主机局部性。
- `internal-fixture / runtime-verified renderer-frame` 证据等级。

同步更新测试文件中描述旧版本和旧哈希的注释，再运行整个渲染器测试：

```powershell
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d --locked --offline
& "$env:USERPROFILE\.cargo\bin\cargo.exe" clippy -p sico-ui-renderer-d2d --locked --offline --all-targets -- -D warnings
```

预期：测试与 Clippy 全部通过。

---

### Task 5: 补齐组件角色、焦点与状态

**Files:**
- Modify: `D:/SorftWare/sico/wit/script-ui-v1/ui.wit`
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/tree.rs`
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/render/win.rs`
- Modify: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/src/events.rs`
- Modify: `D:/SorftWare/sico/runner/sico-runner/src/ui.rs`
- Test: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/frame_corpus.rs`
- Test: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/event_corpus.rs`
- Test: `D:/SorftWare/sico/runner/sico-runner/tests/ui_click_routing.rs`
- Test: `D:/SorftWare/sico/runner/sico-runner/tests/ui_authority.rs`

**Interfaces:**
- Consumes: Task 1 已接受的组件角色和状态合同。
- Produces: 显式主/次按钮角色、可见焦点、禁用状态、所需输入事件及类型化拒绝。

- [ ] **Step 1: 先写合同与生产后端的一致性测试**

覆盖以下具体行为：

- 主按钮和次按钮由显式角色产生，文本相同也能渲染不同角色。
- 未知句柄返回 `unknown-handle`；把角色或状态设置到错误节点返回 `wrong-parent-kind` 或合同指定的闭合错误。
- 无授权调用在任何后端状态变化前返回 `authority-denied`。
- 焦点移动产生确定的焦点帧；禁用控件不交付激活事件。
- 同一事件序列在 `ScriptedUi` 与真实后端上产生相同的 guest 可观察结果。
- 事件队列超过限制时返回既有类型化溢出结果，不静默丢弃。

- [ ] **Step 2: 运行新增测试并确认旧实现拒绝或缺少行为**

```powershell
Set-Location D:\SorftWare\sico
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test -p sico-ui-renderer-d2d --locked --offline
.\tools\verify.ps1 -Scope ui
```

预期：新增用例因角色、状态或事件尚未实现而失败，既有已冻结行为保持原结果。

- [ ] **Step 3: 按已接受合同实现最小状态模型**

实现顺序固定为：UI 树字段与预算检查 → 布局状态 → Direct2D 绘制 → 事件映射 → runner 折叠 → guest 绑定。平台句柄继续遵守 `!Send` / `!Sync`；渲染函数不读取系统时钟和系统主题。

- [ ] **Step 4: 导出每个新状态的实际 PNG**

至少包含：主次按钮、主按钮焦点、禁用按钮、下拉框展开、错误状态、成功状态。使用 Task 3 的 BGRA→PNG 转换命令，并用图像读取工具逐张检查。

- [ ] **Step 5: 重跑测试并重冻结受影响语料**

重复 Task 4 的摘要生成、更新、跨进程比较和证据登记。完成标准为新增测试、既有测试和真实窗口测试全部通过，且 PNG 目视检查通过。

---

### Task 6: 制作格式转换器的八类参考界面

**Files:**
- Modify: `D:/SorftWare/Sico Prism/apps/converter/converter.sico`
- Modify: `D:/SorftWare/sico/runner/sico-runner/tests/g6_converter_pilot.rs`
- Create: `D:/SorftWare/Sico Prism/reference/converter/empty.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/ready.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/progress.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/success.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/error.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/narrow-long-path.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/focus.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/dropdown.png`
- Create: `D:/SorftWare/Sico Prism/reference/converter/README.md`

**Interfaces:**
- Consumes: 现有 `sico.ui.*`、`sico.picker.*`、`sico.fs` 和 `image-codec@1` 能力，以及 Task 5 已交付的状态接口。
- Produces: 可重复生成的八种真实应用状态和对应视觉证据。

- [ ] **Step 1: 在 e2e 中为八种状态添加固定输入**

每种状态记录：窗口尺寸、源文件夹具、目标格式、进度值、事件序列和预期文字。长路径夹具同时包含中文、空格和超过预览区宽度的路径；错误夹具分别覆盖无权限与无效图片。

- [ ] **Step 2: 调整转换器布局**

按 DESIGN.md §7 组织标题区、工作区、状态与动作区。主操作使用显式主按钮角色，次要操作使用次按钮角色；状态文本与进度值来自真实应用状态。

- [ ] **Step 3: 运行转换器端到端测试**

```powershell
Set-Location D:\SorftWare\sico
& "$env:USERPROFILE\.cargo\bin\cargo.exe" test --locked --offline --manifest-path runner\sico-runner\Cargo.toml --test g6_converter_pilot
```

预期：测试通过，无 `ENV_LIMIT`。JPEG 相关结果以当前 `image-codec` 实测能力为准，未接通的能力保持类型化拒绝并登记。

- [ ] **Step 4: 导出并审核八张 PNG**

将八张图与对应 UI 状态、哈希和生成命令写入 `reference/converter/README.md`。逐张检查信息层级、对齐、长路径、焦点、下拉框、错误恢复和主操作唯一性。

完成标准：八张图全部来自真实 Sico 源码编译后的真实后端；证据标为 `clean-room-consumer`。

---

### Task 7: 对比度、文本和输入边界验收

**Files:**
- Modify: `D:/SorftWare/Sico Prism/DESIGN.md`
- Modify: `D:/SorftWare/Sico Prism/reference/converter/README.md`
- Test: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/frame_corpus.rs`
- Test: `D:/SorftWare/sico/crates/sico-ui-renderer-d2d/tests/layout_corpus.rs`

**Interfaces:**
- Consumes: Prism 色板、真实字体环境和八类参考状态。
- Produces: 可复核的对比度结果、文本边界证据和键盘事件证据。

- [ ] **Step 1: 自动计算 DESIGN.md 中全部前景/背景组合**

使用 WCAG 相对亮度公式：通道先归一化，`c <= 0.04045` 时使用 `c / 12.92`，其余使用 `((c + 0.055) / 1.055)^2.4`；亮度为 `0.2126R + 0.7152G + 0.0722B`，对比度为 `(Llighter + 0.05) / (Ldarker + 0.05)`。

预期至少复现：14.39、5.74、4.99、4.53、6.18、5.94、4.78（允许四舍五入到两位小数的误差）。新增组合低于目标时修改色板并重新冻结相关语料。

- [ ] **Step 2: 添加中文、长文本与换行边界场景**

覆盖中文标题、中英文混排、空字符串、64 KiB 合法上限、limit+1 拒绝、4096px 文本裁切边界、长路径和窄窗口。检查布局摘要有意更新，帧 PNG 无重叠和错误截断。

- [ ] **Step 3: 验证键盘与焦点**

按视觉顺序遍历全部可操作控件，验证焦点始终可见、禁用项不可激活、下拉选项可通过键盘选择、关闭事件保持幂等。实际支持的按键与事件顺序写入参考说明。

---

### Task 8: 全量验证与交付登记

**Files:**
- Modify: `D:/SorftWare/sico/docs/STATUS.md` 中由治理流程指定的当前状态段
- Modify: 本计划 Task 1 分配的 STEP 文件
- Modify: `D:/SorftWare/Sico Prism/DESIGN.md`
- Modify: `D:/SorftWare/Sico Prism/STEPS.md`

**Interfaces:**
- Consumes: Tasks 1–7 的测试、PNG、哈希和合同记录。
- Produces: 可复核的 Prism v1 交付结论和具名残余。

- [ ] **Step 1: 从干净命令运行统一 UI 验证**

```powershell
Set-Location D:\SorftWare\sico
.\tools\verify.ps1 -Scope ui
```

预期：全部 `[PASS]`，无 `ENV_LIMIT`；日志位于 `target/verify-logs/`。

- [ ] **Step 2: 运行 runner 全量验证**

```powershell
.\tools\verify.ps1 -Scope runner
```

预期：独立 runner workspace 全部测试通过。

- [ ] **Step 3: 运行核心工作区验证**

```powershell
.\tools\verify.ps1 -Scope core
```

预期：格式、Clippy、workspace 测试和模块边界全部通过。

- [ ] **Step 4: 检查最终差异与文档一致性**

```powershell
git status --short
git diff --check
```

逐项确认：令牌版本、测试摘要、证据 JSON、组件注释、支持能力和参考 PNG 使用同一套 `prism-v1` 语义。测试生成的临时 `.bgra` 文件留在 `target/`，不列入交付物；参考目录只保留审核后的 PNG 和说明。

- [ ] **Step 5: 记录结果**

在分配的 STEP 文件中写明实际命令、平台、通过数量、证据等级、真实窗口结果、PNG 审核结果和残余限制。只有全部首版验收项具备证据时，才把 DESIGN.md 的状态从“设计提案”更新为“Prism v1 已实现”。
