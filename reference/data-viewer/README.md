# Data Viewer 参考帧（`csv-io@1.0.0` + `dataframe@1.0.0` + `ui@2.0.0`）

本目录由 `tools/export-data-viewer.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

- **证据主机**：`SUN-NOTE`（Windows x64，`offline-96` 确定性离屏帧）
- **工具链**：编译器 `1.100.0-x86_64-pc-windows-gnu` / runner `1.100.0-x86_64-pc-windows-gnu`
- **sico HEAD**：`9268712`（含本地未提交的 prism-v2 材质调整，以 runner SHA-256 为准）
- **二进制与包 SHA-256**：
  - `sico.exe`: `185b5ab4b865f639c62bae3f5ae99e17b049d358bd60b9fa586ee450ef81a064`
  - `sico-runner.exe`: `b3665cb6d50000014da81024f9d67812abe13877779ad216c65b472ae37fa097`
  - `apps/data-viewer/data-viewer.wasm`: `9434f608c919a8fbe4c624bb0327f0a60d699aba12415b4f572ef5930f4bfa26`
  - `apps/data-viewer/pkgs/csv_io.sapp`: `b1b25959d2565c8b66be19b91ab85cfc4ab2dbf0ea95509c005b0932cdd82c4c`
  - `apps/data-viewer/pkgs/dataframe.sapp`: `ecb0a4dd1de7ba343b52fab20ddfa6b4d14392d225799505ff5838746a20044b`
- **默认拒绝校验**：不传 `--grant-ui` 运行 `data-viewer.wasm` 实测 `exit=121`。

## 生成命令

```powershell
pwsh -NoProfile -File tools/export-data-viewer.ps1
```

## 帧清单与哈希

| 文件 | 状态 / 页签 | 尺寸 | DPI | 主题 | BGRA8 SHA-256 | PNG SHA-256 |
|---|---|---|---|---|---|---|
| `tab0-overview-cobalt-mica.png` | Tab 0 数据概览（校验/有效行比例/高分排序）· Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `5b66939272f6a52d0264cef8b59092098333ad1238014f9fc24c8f7ab74c6f63` | `1b503f0e1772f0228e0471db034ab006d266a1ffcbae4097128717a13c756b00` |
| `tab1-grouped-cobalt-prism.png` | Tab 1 分组统计（count/sum/min/max）· Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `2dad2938b6b795ff3a8246af12036a7f66d75d28977c82427b40a107f1f7b763` | `86153c95865bdbf98d9a9046c1db94a720ebaf5bc2cc1e62641fd7d388bed4cc` |
| `tab2-raw-cobalt-mica.png` | Tab 2 原始与校验 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `0dceb7c571cfa2c16896cf4c1964fc80dacd650bcdf86b3138d3effe7abc8616` | `7676f62dda91aafcd58d39b21443444098b16a5f0a63a95c2cc3bef2f9dd3e1d` |
| `error-invalid-csv.png` | Fail-Closed 拒绝视图（csv.invalid-quote）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `eba87a8b2716dacbee8e4b373d1e597933892a70c23b84f8ccf4849e816f6277` | `0acf2f1f78d4f5edb8dd1aaf5ae13050cf4f03fb6db0f3491771a33d5a9ad643` |

## 目视审核

- 已查看本次 4 张离屏帧，文字与控件可辨。未验证真实窗口交互。
