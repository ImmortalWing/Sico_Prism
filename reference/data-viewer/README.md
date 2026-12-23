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
d7a50b5
`
- **二进制与包 SHA-256**：
  - `sico.exe`: `
7795978f45649c8178d136f11729ebe8ea16d5ecb5db9aa69d2172ea315f86ec
`
  - `sico-runner.exe`: `
766718a59d9d43a5f5ab9d7e89ba06c75844fbd045d5025d6e5f5707ccd5d9bb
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
| `tab0-overview-terracotta-mica.png` | Tab 0 数据概览（校验/有效行比例/高分排序）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `8764cdd2f83e231b95756df2214cb63ea4296f46502300b6d492b1fbad20c8bd` | `6e7245c8ae9dbfae7c762d742c33be9d10daf8a5d3df4521f638becd8e57b52f` |
| `tab1-grouped-cobalt-prism.png` | Tab 1 分组统计（count/sum/min/max）· Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `cccc74ebcb56032c2a88cc834dde5153572357bbce9ecfddbec6f350671b4be3` | `0007687b3b7eee054bdff494fd80563961257ffec54ac23dd8be9685ddf36071` |
| `error-invalid-csv.png` | Fail-Closed 拒绝视图（csv.invalid-quote）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `6974ca4d3df1313843c6d299988e8c25d4308d83d3118b45ade6553e5f48db08` | `dbc1067e4ffff9ca70555716d935f72935901fa1cd81439e48ab993c82bce5d4` |

## 目视审核

- 所有 3 张 PNG 经图像读取逐张核对（见交付报告）。
