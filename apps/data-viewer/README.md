# Sico Prism Data Viewer

本目录包含两个独立入口。[stocktake.sico](./stocktake.sico) 的库存盘点格式与运行命令见[首页](../../README.md)。下文介绍 data-viewer.sico 的团队成绩看板。点击“查看规范 CSV”可切换到第三页，数据仅供预览。

外部消费应用：在 `ui@2.0.0` 原生 Direct2D 桌面界面中直接消费 `../sico` 产出的纯 Sico 版本化包 `sico:user/csv-io@1.0.0` 与 `sico:user/dataframe@1.0.0`（通过 `sico-lock.json` 固定 SHA-256，零宿主 I/O 权限）。

## 能力与界面

- **Tab 0 · 数据概览**：实时展示 `csv_io.validate` / `row_count` / `col_count`、`dataframe.validate`、`drop_null` 有效分数行比例（进度条）及 `filter_gt("分数", "85")` + `sort("分数", desc)` 高分列表。
- **Tab 1 · 分组统计**：实时展示 `group_by("团队", "分数", count|sum|min|max)` 的 `SDF1` 聚合结果（`mean`/`std`/`f64` 随 `Float64` 后端支持延后并显式拒绝）。
- **Tab 2 · 原始与校验**：实时展示 `csv_io.canonical_emit` 与 `SDF1` 列式线格式输出（`Scroll` 裁剪）。
- **Fail-Closed 错误视图**（`--dump-error`）：输入未闭合引号等非法 CSV 时，直接展示类型化拒绝类（`csv.invalid-quote`），零静默回退。

## 运行与导出

```powershell
# 编译并导出 4 张双进程确定性参考帧（含 default-deny exit=121 校验）
pwsh -NoProfile -File tools/export-data-viewer.ps1
```

单向边界：`sico` 主仓库不反向依赖 `Sico_Prism`。
