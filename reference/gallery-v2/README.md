# Gallery v2 参考帧（`ui@2.0.0` · `prism-v2-draft`）

本目录由 `tools/export-gallery-v2.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

- **证据主机**：`
SUN-NOTE
`（Windows x64，`offline-96` 确定性离屏帧）
- **工具链**：编译器 `
1.100.0-x86_64-pc-windows-gnu
` / runner `
1.100.0-x86_64-pc-windows-msvc
`
- **sico HEAD**：`
1d4813a
`
- **二进制 SHA-256**：
  - `sico.exe`: `
1834a8b1c5d1e10b5f7e76ffe08371c005d4cac6814d3e1e4569532e8d6d3e77
`
  - `sico-runner.exe`: `
0619856efe3f9cdd70f752cc2bccdcc79da168ab269ed6070330bce60315ec17
`
  - `apps/gallery-v2/gallery-v2.wasm`: `
b95a0749c25d79ac2842025f6f5cd6d8fcdbf0ccf1e3311acdf9ca6f6bb43df8
`
  - `apps/gallery-v2/gallery-v2.sapp`: `
cc78fb937c28efcf05f1b6a7ee3ddc0930b3cdaee863f13047566daeac5461ab
`
- **默认拒绝校验**：不传 `--grant-ui` 运行 `gallery-v2.wasm` 实测 `exit=121`。

## 生成命令

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/export-gallery-v2.ps1
```

## 帧清单与哈希

| 文件 | 状态 / 页签 | 尺寸 | DPI | 主题 | BGRA8 SHA-256 | PNG SHA-256 |
|---|---|---|---|---|---|---|
| `tab0-overview-terracotta-mica.png` | Tab 0 总览 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `96ea58cf92ddf656eac8bbaec13c9ba8d46449d64b5cf948bad1eb878d86dfe3` | `081db092b63e693e78e779f73893f00013cf6e49b786a107f8349041124bf902` |
| `tab0-overview-cobalt-prism.png` | Tab 0 总览 · Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `33684ed7862ddc4d32cc664aa36a45783658aefa76cf16e324a62e16700dd224` | `7b75d9c40012c318d71bf7365220f7e35e77b504723fddcda8cefe5fbd13b822` |
| `tab1-controls.png` | Tab 1 基础控件 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `ef0154ef4cf6cc276ffaf4f6f46dc234033fc657265e338439ded6b8558d782a` | `652f87eaecbf9e7ddd6c1b99f320605db4f93d91f76b30fa84bf874e765dba11` |
| `tab2-layout.png` | Tab 2 布局与滚动 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `189e2b30a424398907c2649fd8268f1f2537ee18e7a5b9e732451b8897d7e44a` | `58de92ab24a0bb3a7b46febc6e42f2b66380fc643a85b116f1b66dda023dda3f` |
| `tab3-feedback.png` | Tab 3 反馈与媒体 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `4615d41f4295985757f0b404de2d592df67e202d9c5585982aead34dabf289dc` | `7104017a5bb35120c440872b55123cf441c730ce296fdb50146dee5d656a63db` |
| `tab4-tokens.png` | Tab 4 设计令牌 · Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `a7a0bacd53152b5f7d4b24ef56837db97534b58a7f09612492a78b84709fa8d1` | `4a85b369dada16e2c743f9d75cf9c4ca27a9617be2b02370c70cdbb82eda75c3` |

## 目视审核

- 所有 6 张 PNG 经图像读取逐张核对（见交付报告）。
