# Gallery v2 参考帧（`ui@2.0.0` · `prism-v2-draft`）

本目录由 `tools/export-gallery-v2.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

- **证据主机**：`
SUN-NOTE
`（Windows x64，`offline-96` 确定性离屏帧）
- **工具链**：编译器 `
1.100.0-x86_64-pc-windows-gnu
` / runner `
1.100.0-x86_64-pc-windows-gnu
`
- **sico HEAD**：`
6419373
`
- **二进制 SHA-256**：
  - `sico.exe`: `
0111fd0a5bd5d8d378c2fd4d0d3f31611f32f65fa08887d718f1e51223262477
`
  - `sico-runner.exe`: `
829f3e79fb52b29f27f7fac5f08af575204141f732dbb4621c681d75ae68a136
`
  - `apps/gallery-v2/gallery-v2.wasm`: `
3100a8dd10ec8acdbbcd7a86aa5896c11d40ed5eaa8533cf0ddc7ed13701dbee
`
  - `apps/gallery-v2/gallery-v2.sapp`: `
56314058a2080b141a9ef628fe66af13caa20fbfe54ee8e37534a88f67e7fb6a
`
- **默认拒绝校验**：不传 `--grant-ui` 运行 `gallery-v2.wasm` 实测 `exit=121`。

## 生成命令

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/export-gallery-v2.ps1
```

## 帧清单与哈希

| 文件 | 状态 / 页签 | 尺寸 | DPI | 主题 | BGRA8 SHA-256 | PNG SHA-256 |
|---|---|---|---|---|---|---|
| `tab0-overview-cobalt-mica.png` | Tab 0 总览 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `f002f6f5c552101af012aa47459d422230a18e20cbce2ef282042a49861400cf` | `649f8f9cce4b29d5b14aa58821b1f9537c86003f6d3aa6576f0fc3c87d0fa51b` |
| `tab0-overview-cobalt-prism.png` | Tab 0 总览 · Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `fbae0ceed49b825cc0b658fa80e2f0fe69f258e555b2ec36a9227fd609bf12d4` | `def0904c6677127f947117997276f581a79083634e6cc3992c547660b55903e2` |
| `tab0-overview-cobalt-glass.png` | Tab 0 总览 · Cobalt + Glass | `960×640` | `offline-96` | `cobalt-glass` | `a5be745733ee00b71c68f92dd31226f458a2977bfcb01e46019652115e34bd89` | `1e2f3d6a86072adf668c897097fd8c76a38a07864e8294ad766b21908d144359` |
| `tab0-overview-terracotta-mica.png` | Tab 0 总览 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `dcc320b830a9e509b60248ee0e6568b91fe2f90f060710e1a0a330f1f5fb444e` | `3689eb4daf3858cc29c1e985a665c79fe1f7d40ee5cfcc774a55b601f24c2893` |
| `tab0-overview-terracotta-glass.png` | Tab 0 总览 · Terracotta + Glass | `960×640` | `offline-96` | `terracotta-glass` | `ad8833137d3316ac5732459dacf8b0401cb2fcf260e0e4e34d56c8a8fec65c47` | `b9c6e737c56ccd912f5de0dc81eb7c385bb8e64f50da309e958488a25499760d` |
| `tab1-controls.png` | Tab 1 基础控件 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `cf5835059c03422639133498b38089fb164b8d557daa3d8e0e078803bca6a09d` | `b3f5b62a441fefb676f491b2baa811718e056237b00b983395de7a74f62e80ae` |
| `tab2-layout.png` | Tab 2 布局与滚动 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `da9aaa193f33cff3c1ccc9d5de2bd97f137b44493524b113315f8a76aeb384a5` | `2bc121fa7d7cfeb891251821e3effa9c329f7e7e51730bc4fa2130985af76304` |
| `tab3-feedback.png` | Tab 3 反馈与媒体 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `763478742ecfd8f81e5cdef2f932c33ccc40fd954fa52f1eed28fd553bd0ec2c` | `d3320a6b4712cd605398faad0c8d4ef3d691565a5d35d9ddfe234ea285c34756` |
| `tab4-tokens.png` | Tab 4 设计令牌 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `c8b49f8360d572aa86a51c966d44be5d4a05113d60c0c032c5d75f05ddf009ae` | `1589fd9369ae7bf93153623a1744257eb6870b938cb76b6b5a71a61bfeb2fa9c` |
| `desktop-controls-cobalt-mica.png` | `--dump-desktop` · TreeView / Table / TextArea / Toast · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `b64d608adc3c4d47d454f019dd406ed8b6093a4f375d884ad0164c6adb6b6ea5` | `e399571dd10bfaa422e1005f3c1280e25426e638dff538c82a35a4d983b270a0` |
| `overlay-modal-menu-cobalt-prism.png` | `--dump-overlays` · Modal / ContextMenu / Toast 叠加层 · Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `9f52b00fe1b4f11372694832be462ce2bc84253d0836d8d6c82b1ab77658f4e1` | `c0fe9ed49dc0ad139c517dec359a804decbdbc1eb6a0c604de5d83207761c683` |

## 目视审核

- 所有 9 张既有 PNG 与新增 2 张桌面控件参考帧（`desktop-controls-cobalt-mica.png`、`overlay-modal-menu-cobalt-prism.png`）经图像读取逐张核对：无单元格溢出、无徽章与 Toast 重叠、字体清晰（`Noto Sans SC` + 方案 1 配色）、Modal 遮罩与 ContextMenu 层级清晰。
