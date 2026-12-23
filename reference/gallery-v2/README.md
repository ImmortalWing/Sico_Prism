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
d7a50b5
`
- **二进制 SHA-256**：
  - `sico.exe`: `
7795978f45649c8178d136f11729ebe8ea16d5ecb5db9aa69d2172ea315f86ec
`
  - `sico-runner.exe`: `
766718a59d9d43a5f5ab9d7e89ba06c75844fbd045d5025d6e5f5707ccd5d9bb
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
| `tab0-overview-terracotta-mica.png` | Tab 0 总览 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `9ab33841707888d2e72d315e431452fc94ae297457e4e7618dd371e1de847ed1` | `a28cda4fda8d900efdc3ca5a28d8ab4f091bdd7026983807087b815627377952` |
| `tab0-overview-cobalt-prism.png` | Tab 0 总览 · Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `825cd15bbf8f33b0ef2499a70a95f707db7e6ea9ac3093c717d188f3b5d66562` | `711e58b9e19d0d5430b74c7b5a83e0aa183eff09b5fb69eb88aed1020affe8ea` |
| `tab0-overview-terracotta-glass.png` | Tab 0 总览 · Terracotta + Glass | `960×640` | `offline-96` | `terracotta-glass` | `75573eb56cf16facb6653b62fac51b0d31f356f8ba37b9a1948609385cf951fa` | `737efdd24d680220f1d58db0b2ba1fdd3af6f9beb3ec8e214fea1e26922ce836` |
| `tab1-controls.png` | Tab 1 基础控件 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `d17acedd4b33ee678a034394542e4b79a0e59c95eb2eb2afe578acd51386f687` | `1d8a6fb1d1a29c0cc2bbdf861d37313110166fe67742a46ebd1492361fac9936` |
| `tab2-layout.png` | Tab 2 布局与滚动 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `4d00495eb76d64ba349820c4dfa639eef82c253a1060e0a2a93acb0263d14240` | `2617d6322f6d4d387e6c58f1c9fccb1cd9677ff29341c7baa24d4386fc95c378` |
| `tab3-feedback.png` | Tab 3 反馈与媒体 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `a32f837f8ffbbacd45a73f87bc07341e7889a03bdec2cf29478749cdaaf0b41d` | `433a2518ed63b82c15a2332bf2c7a88df206f8488f7664417c4ae7ba94d1f815` |
| `tab4-tokens.png` | Tab 4 设计令牌 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `3d82f0a2a01146d69b1c534790ac2fd2cf50ee36d815385b9c948b48baa5b448` | `bc14b2d5b8cd14ca53802945c88669d9676df90cb31098b4c3610b3d14d5795d` |

## 目视审核

- 所有 6 张 PNG 经图像读取逐张核对（见交付报告）。
