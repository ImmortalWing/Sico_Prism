# Gallery v2 参考帧（`ui@2.0.0` · `prism-v2-draft`）

本目录由 `tools/export-gallery-v2.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

- **证据主机**：`SUN-NOTE`（Windows x64，`offline-96` 确定性离屏帧）
- **工具链**：编译器 `1.100.0-x86_64-pc-windows-gnu` / runner `1.100.0-x86_64-pc-windows-gnu`
- **sico HEAD**：`9268712`（采集时含本地材质与主题重绘改动，以 runner SHA-256 为准）
- **二进制 SHA-256**：
  - `sico.exe`: `185b5ab4b865f639c62bae3f5ae99e17b049d358bd60b9fa586ee450ef81a064`
  - `sico-runner.exe`: `0505bcef924fd0df5c00552d1e330b57d427ce983a26cd289359899be5c44724`
  - `apps/gallery-v2/gallery-v2.wasm`: `fe7480ca4dc5eee4d449e889a98e3ddd6fd46284ca1bcb31cfa303050c5123d9`
  - `apps/gallery-v2/gallery-v2.sapp`: `d470236be153cbae5056e121a3e1257c7b215d29c0d17f2302e547783272e9c0`
- **默认拒绝校验**：不传 `--grant-ui` 运行 `gallery-v2.wasm` 实测 `exit=121`。

## 生成命令

```powershell
pwsh -NoProfile -File tools/export-gallery-v2.ps1
```

## 帧清单与哈希

| 文件 | 状态 / 页签 | 尺寸 | DPI | 主题 | BGRA8 SHA-256 | PNG SHA-256 |
|---|---|---|---|---|---|---|
| `tab0-overview-cobalt-mica.png` | Tab 0 总览 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `d7637aa9d458dfe1096a3d1b4762439ac81289721b95c905a04e2b05d2eeb0f6` | `af729fef6e4d65f1e95253b7eb8b123b33dc8ad07e15c296735d155c77360c0d` |
| `tab0-overview-cobalt-prism.png` | Tab 0 总览 · Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `d6a26edc31fa01b9c694280a38e8b4d1472eeef90083be83d4d25865576dd031` | `744e40b93b6c790590a48a9701b476882cf44e63f96979730d855b8c9a3d4f7f` |
| `tab0-overview-cobalt-glass.png` | Tab 0 总览 · Cobalt + Glass | `960×640` | `offline-96` | `cobalt-glass` | `7744a65e654f6f630ae1068db3da9887cecb7e5e6a05e43e3145d7f722ce25d6` | `e7b2789d3294553a522c41dd6cefe6b8053515c9be528812fb05e24a17cd0f19` |
| `tab0-overview-terracotta-mica.png` | Tab 0 总览 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `f8852151ab650b6be54b5f206a7276ee82ce9337c8ad2ba13113075a7ddf22b0` | `af77ba19e26ab59127865b717b27b9e570e45283db4b98bc3783b04dc8fa5b6d` |
| `tab0-overview-terracotta-glass.png` | Tab 0 总览 · Terracotta + Glass | `960×640` | `offline-96` | `terracotta-glass` | `51aef36ac51717b973d40d23762f9d363cd89d2cc2399f92e845a95688b142de` | `cbc204eab93818952ae47978d5577f517fa3c228674cf7825ffa371391269e93` |
| `tab1-controls.png` | Tab 1 基础控件 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `b8b503c53c962e5b6b7fdaa59c5c1b9e284c5007e94e301d4771f12bdecb70d6` | `be39a7b9b48250af11e5fb4da0a1016fd800ba416f090f3bd986a874fbb619e2` |
| `tab2-layout.png` | Tab 2 布局与滚动 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `761c0c72685e6907d2d786950d01a88d1b98dfd1ea3ce40bfca737da8ef315ec` | `9ddb029be95ab29957f29e1f7923c62d74ad269ac34586120d13fbd8b5dbbbb3` |
| `tab3-feedback.png` | Tab 3 反馈与媒体 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `1da3981bbc9bf99a24bad5b6023d8dbdb97be2883573e2f26f687fc941c75970` | `92d8196c4a9899a54a8a7d75fbdce2c8ab6b686591c9f28d16050e109ee5714e` |
| `tab4-tokens.png` | Tab 4 设计令牌 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `5f74660fd9d139b71ee375ffdb499cd009d27fec4f0dbfb59503f295d108287a` | `2f1447f5e6b9f10566e0531ee42a250da2d0a641efb2c926ee2d6bce66f010eb` |
| `desktop-controls-cobalt-mica.png` | 桌面控件 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `2dd1fbd6b8f03f87b049d5728de30c39cc04adfe5fd096dcf45f212b1d1621b3` | `fd557139556bb6ab8b0c27466312a589ef99f50c33b96c97936fb7cf0f26b238` |
| `overlay-modal-menu-cobalt-prism.png` | 浮层 · Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `3200d2d83510295adacc49abc091b03bc037c70d467498c78d44d820c59fec30` | `286eb5672f021e79316e917b362fd0dae9e126f30525fabf1e3e62aa9110b13b` |

## 目视审核

- 已查看 11 张离屏帧，标题与控件可辨，五张总览帧的选项与材质、主色一致。更新交互等待和包预算后再次导出，11 张图的 PNG 与 BGRA8 哈希均未变。
