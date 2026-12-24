# Data Viewer 参考帧（`csv-io@1.0.0` + `dataframe@1.0.0` + `ui@2.0.0`）

本目录由 `tools/export-data-viewer.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。

- **证据主机**：`SUN-NOTE`（Windows x64，`offline-96` 确定性离屏帧）
- **工具链**：编译器 `1.100.0-x86_64-pc-windows-gnu` / runner `1.100.0-x86_64-pc-windows-gnu`
- **sico HEAD**：`b75edea`
- **二进制与包 SHA-256**：
  - `sico.exe`: `185b5ab4b865f639c62bae3f5ae99e17b049d358bd60b9fa586ee450ef81a064`
  - `sico-runner.exe`: `60155f3e94e7f2530e32b9f6fe802fe6bdda64697ef1f0078bf5ac3c2e5e42d7`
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
| `tab0-overview-cobalt-mica.png` | Tab 0 数据概览（校验/有效行比例/高分排序）· Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `99ccdaa832226af3a5f4a6cecc2cf4a359dfea34b6cb5125fdc2ce39bde8c0c8` | `bee93028f3bb16e0a41e7fa0704b1f59216d764321729ea1e3394e48b5a6e765` |
| `tab1-grouped-cobalt-prism.png` | Tab 1 分组统计（count/sum/min/max）· Cobalt + Prism | `960×640` | `offline-96` | `cobalt-prism` | `9d05ff4a3d864bdfb6846926ab6f8d7e7f4d2a78279a848b590c76da37ed7df5` | `61db7c765fffb563b800b4962ec36fd38dc410e644c815728645096e5f145947` |
| `tab2-raw-cobalt-mica.png` | Tab 2 原始与校验 · Cobalt + Mica | `960×640` | `offline-96` | `cobalt-mica` | `4d79d5902c474a43f03018ff490fb3ddacb06e94d2855176539ef3d8444888ca` | `aba49a678c5608ee853f91d5ae774ac728631d92c0a42c5c001ff0c16f23a6eb` |
| `error-invalid-csv.png` | Fail-Closed 拒绝视图（csv.invalid-quote）· Terracotta + Mica | `960×640` | `offline-96` | `terracotta-mica` | `5e19984cecc27620fff1dd8845ae937b77408f43998a3c7739091e384b16e41c` | `530521471ad4fce77845fc1ccd51c63078241dc58da44593242210a3e90d5c9c` |

## 目视审核

- 4 张离屏帧均已逐张查看。概览按钮、分组统计、可滚动原文与 CSV 拒绝信息可辨。未验证真实窗口点击。
