# Sico Prism 实施步骤

> 约束见 `AGENTS.md` 与 `DESIGN.md`。Prism 使用 `../sico`，主仓库不反向加载 Prism。

## 已完成

1. **Prism 基线**：prism 令牌、图片预览、converter/gallery 迁移；`reference/baseline/` 因 `frame_digest` 保持无时钟逐字节一致，维持冻结未改动。
2. **2a 工具与导出脚本**：修复退出码、package/picker/fs 参数、陈旧二进制拒绝与显式 `--show-window`；抓帧校验尺寸/DPI/双抓哈希，导出清理陈旧 BGRA；提供 `tools/export-converter-offline.ps1`、`tools/export-converter.ps1` 与 `tools/export-gallery.ps1`。
3. **转换器**：现有数值/字节原语完成 PNG→PNG；880×560 中文布局、`ui-smoke`、run-until-closed；RFC-0057 保持 withdrawn。
4. **ui@1.1 迁移**：converter 与 gallery 均已迁移 `ui@1.1`、`button_role`（每视图唯一 `primary`）、四事件与 `wait_event`；转换器九类 fail-closed 用例通过（单列为 `clean-room-consumer`）。
5. **设计合同**：`prism-v1.1`、16 色 parity、16 组对比度和强交互边界。
6. **八张 converter 参考帧**：前六张（`empty`/`ready`/`progress`/`success`/`error`/`narrow-long-path`）通过双进程 `--dump-frame` 完成纯离线确定性导出；`focus`/`dropdown` 在 DPI 96、关闭动效下完成两次一致真实窗口抓帧（含 dropdown popup `CONTROL_PADDING_H` 水平内边距）；八张 PNG 全部目视审核并在 `reference/converter/README.md` 记录尺寸、哈希、DPI、主机与独立工具链身份。
7. **Gallery 重冻结**：`apps/gallery/gallery.sico` 更新至 `[Token: prism-v1.1]` 与 `button_role`（`btn_complete` 为 `primary`，其余 6 按钮为 `secondary`）并重编 `apps/gallery/gallery.wasm`；`tools/export-gallery.ps1` 完成四视图（`default`/`palette`/`states`/`spectrum`）双进程 `--dump-frame` + `--show-window` DPI 96 实窗核验与目视审核，并在 `reference/gallery/README.md` 记录完整身份与哈希。

## 残余与外部/后续合同项

1. **JPEG 包重钉（外部/后续门）**：`guests/image-codec` 源码已实现 `decode-jpeg`/`encode-jpeg`，但已提交的 `image-codec-core.wasm` 仍为旧 PNG-only 构建；本机暂缺 `wasm32-unknown-unknown` target 与 crates.io 离线缓存（`png`/`jpeg-decoder`/`jpeg-encoder`），需 owner 授权安装/拉取后重新构建并重钉 `.wasm`/`.sapp`。
2. **原子写（已闭环 2026-12-23）**：`sico.fs.write` 已升级为同目录临时文件写入 + `sync_all` + `symlink_metadata` 复检 + `rename` 原子替换（见 `runner/sico-runner/src/fs_host.rs` `buffered_write_tests` 2/2）。
3. **后续设计提案（未实现）**：`DESIGN.md §7`（`v0.2` / `prism-v2-glass` 毛玻璃与控件扩展）保持未实现提案状态。

## 最终验收

主仓库：

```powershell
.\tools\verify.ps1 -Scope ui
.\tools\verify.ps1 -Scope runner
.\tools\verify.ps1 -Scope core
.\tools\verify.ps1 -Scope docs
.\tools\verify.ps1 -Scope match
```

Prism：

```powershell
.\tools\test-run-app.ps1
.\tools\test-capture-tools.ps1
.\tools\test-converter.ps1
.\tools\verify-converter.ps1
.\tools\check-token-parity.ps1
.\tools\check-contrast.ps1
```

九用例单列为 `clean-room-consumer`。JPEG 包重钉和原子写仍是具名外部/后续合同残余，不伪造成完成。
