# Data Viewer 参考帧（Phase D4 · `csv-io@1.0.0` + `dataframe@1.0.0` + `ui@2.0.0`）

本目录由 `tools/export-data-viewer.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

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
- **二进制与包 SHA-256**：
  - `sico.exe`: `
1834a8b1c5d1e10b5f7e76ffe08371c005d4cac6814d3e1e4569532e8d6d3e77
`
  - `sico-runner.exe`: `
0619856efe3f9cdd70f752cc2bccdcc79da168ab269ed6070330bce60315ec17
`
  - `apps/data-viewer/data-viewer.wasm`: `
8aede7c0f3835453c38bed294f013e51d4eeb18696b3153eed903893c7e2034d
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
| `tab0-overview-terracotta-mica.png` | Tab 0 数据概览（校验/有效行比例/高分排序）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `5cf1b7d6645006475239084605c56c1806b0cf048d98f0336a530db0f7850553` | `2eb48eabbf5383bb486fecaa6ec3849e2ee34f7d8b93cce2e942d5e36fe6040a` |
| `tab1-grouped-cobalt-prism.png` | Tab 1 分组统计（count/sum/min/max）· Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `ad32cc3bf6e9b9ba925a734d2aad0e77445786238c543fa6fea0372127b8e93d` | `2b7db6d19c5294e4074b0dce8f45ca219dcd0e595bc90973b33fd2c9f25d9945` |
| `error-invalid-csv.png` | Fail-Closed 拒绝视图（csv.invalid-quote）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `2abe44dfae7bcdfb5d11896de902e4f0572243f7ad848c633654dca2b6fa307b` | `a2ee36bbbd3c269ec4c7570455f0f40b1035762c2ce13c737688a36fc114213d` |

## 目视审核

- 所有 3 张 PNG 经图像读取逐张核对（见交付报告）。
