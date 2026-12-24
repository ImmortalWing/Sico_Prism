# Sico Prism 开发者指南

[开发与性能方案](./DEVELOPMENT.md) · [设计规范](./DESIGN.md) · [验证工具](./tools/README.md)

在 dev 开发应用。main 提供使用示例，archive/development-history 保留历史过程。

用 Sico 写一个能核对库存的程序，再看看同一套 CSV 包怎样支撑 Windows 原生数据看板。

## 先运行库存盘点

[盘点程序](./apps/data-viewer/stocktake.sico) 从标准输入读取[示例 CSV](./apps/data-viewer/stocktake.csv)，计算实盘数量与账面数量的差额。阅读时可以从 `reconcile` 开始，跟着一条记录看 `Count`、`Variance`、`match` 和 `Result` 怎样配合。程序只使用锁定的 CSV 包，无需向来宾授予文件或桌面权限。

在 Windows x64 上使用 PowerShell 7。将两个仓库并排放置，在相邻的 `sico` 仓库按其工具链要求运行 `cargo build --locked -p sico-cli` 和 `cargo build --locked --manifest-path runner/sico-runner/Cargo.toml`。随后从本仓库根目录运行以下命令。

```powershell
$wasm = Join-Path $env:TEMP ("stocktake-" + [guid]::NewGuid() + ".wasm")
& ../sico/target/debug/sico.exe build --profile script-v0 -o $wasm ./apps/data-viewer/stocktake.sico
if ($LASTEXITCODE) { throw "stocktake build failed" }
Get-Content ./apps/data-viewer/stocktake.csv | & ../sico/runner/sico-runner/target/debug/sico-runner.exe --json --fuel 8000000000 --package ./apps/data-viewer/pkgs/csv_io.sapp $wasm
```

这三行分别对应盘亏 3 件、账实相符、盘盈 5 件。

```csv
sku,delta,status
101,-3,short
102,0,match
103,5,over
```

输入表头为 `sku,book,counted`。三列均限 0 到 999999999 的十进制整数，多位数不带前导零。每个货号出现一次，最多 32 条数据、4096 字节。失败时程序以非零状态退出。运行 `pwsh -NoProfile -File ./tools/test-stocktake.ps1` 可检查示例、边界与错误输入。

## 体验原生桌面

[数据看板](./apps/data-viewer/README.md) 使用团队成绩数据，展示筛选、排序、分组与原文校验。它与上面的命令行盘点程序共用 CSV 包，两者输入格式不同。启动器为窗口显式启用 UI。

```powershell
./tools/run-app.ps1 -App data-viewer -Theme cobalt-mica
./tools/run-app.ps1 -App gallery-v2 -Theme cobalt-prism
```

![CSV 数据概览](./reference/data-viewer/tab0-overview-cobalt-mica.png)

- [控件画廊](./apps/gallery-v2/README.md)展示主题、交互控件与浮层。可直接浏览[画廊参考图](./reference/gallery-v2/README.md)。
- [设计规范](./DESIGN.md)与[工具说明](./tools/README.md)记录主题和验证方式。
- [PNG 转换器](./apps/converter/converter.sico)保留为文件选择、编解码和权限回归案例。[八个窗口状态](./reference/converter/README.md)可供对照。
