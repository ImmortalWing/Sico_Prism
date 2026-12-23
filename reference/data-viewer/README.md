# Data Viewer 参考帧（Phase D4 · `csv-io@1.0.0` + `dataframe@1.0.0` + `ui@2.0.0`）

本目录由 `tools/export-data-viewer.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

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
- **二进制与包 SHA-256**：
  - `sico.exe`: `
0111fd0a5bd5d8d378c2fd4d0d3f31611f32f65fa08887d718f1e51223262477
`
  - `sico-runner.exe`: `
829f3e79fb52b29f27f7fac5f08af575204141f732dbb4621c681d75ae68a136
`
  - `apps/data-viewer/data-viewer.wasm`: `
74b23b28ffeb696189341e501084390c7ff846ea39da51ea37334c5756291500
`
  - `apps/data-viewer/pkgs/csv_io.sapp`: `
b1b25959d2565c8b66be19b91ab85cfc4ab2dbf0ea95509c005b0932cdd82c4c
`
  - `apps/data-viewer/pkgs/dataframe.sapp`: `
ecb0a4dd1de7ba343b52fab20ddfa6b4d14392d225799505ff5838746a20044b
`
- **默认拒绝校验**：不传 `--grant-ui` 运行 `data-viewer.wasm` 实测 `exit=121`。

## 生成命令

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/export-data-viewer.ps1
```

## 帧清单与哈希

| 文件 | 状态 / 页签 | 尺寸 | DPI | 主题 | BGRA8 SHA-256 | PNG SHA-256 |
|---|---|---|---|---|---|---|
| `tab0-overview-cobalt-mica.png` | Tab 0 数据概览（校验/有效行比例/高分排序）· Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `304e16d2eca469267859185778a41aa32916dafa0e05c7a8f4c65208465cbc08` | `90aee61d1e4256db4fe81b0973295a359c4dbf6d40301e81063018b95d0a8433` |
| `tab1-grouped-cobalt-prism.png` | Tab 1 分组统计（count/sum/min/max）· Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `9d05ff4a3d864bdfb6846926ab6f8d7e7f4d2a78279a848b590c76da37ed7df5` | `61db7c765fffb563b800b4962ec36fd38dc410e644c815728645096e5f145947` |
| `error-invalid-csv.png` | Fail-Closed 拒绝视图（csv.invalid-quote）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `5e19984cecc27620fff1dd8845ae937b77408f43998a3c7739091e384b16e41c` | `530521471ad4fce77845fc1ccd51c63078241dc58da44593242210a3e90d5c9c` |

## 目视审核

- 所有 3 张 PNG 经图像读取逐张核对（见交付报告）。
