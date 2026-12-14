# Sico Prism — Galaxy 演示

`apps/galaxy/galaxy.sico` 是一个 **Sico Prism** 演示程序：它用纯 v0 整数算术在
**480×300** 画布上逐像素生成一个确定性的螺旋星系位图（BGRA8），并在一个真实的
`sico:script/ui@1` 窗口里显示（`sico.ui.image_preview` + `sico.ui.draw_image`），
配以标题、副标题、进度条、下拉框和 `Regenerate`/`Exit` 按钮。

本演示证明：Sico 源码经真实编译器构建后，由真实 runner 以 `--grant-ui` 创建真实
OS 窗口、由真实 Direct2D 渲染器呈现，并可通过脚本抓取 client 区像素作为参考帧。
参考帧见 `../reference/galaxy/`。

## 重新生成源码

`galaxy.sico` 是 **生成产物**（`tools/gen_galaxy.js` 生成），调色板/字节段不要手改。

```powershell
node tools\gen_galaxy.js            # 重新生成 apps/galaxy/galaxy.sico
node tools\gen_galaxy.js --selfcheck  # 像素级自检：98 色、星点密度、旋臂渐变、确定性
```

自检打印：调色板 98 项（32 级×3 色相+2 星点）、星点占比、旋臂区相邻亮度级差 ≤2 的
比例，并断言 `≤0.4%` 与 `≥95%`。

## 构建

使用 `script-v0` 构建档案（Script ABI：`ScriptInput`/`ScriptOutput`）。

```powershell
Remove-Item "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" -ErrorAction SilentlyContinue
& D:\SorftWare\sico\target\release\sico.exe build --profile script-v0 `
  -o "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" `
  "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.sico"
```

## 运行

runner 在 `D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe`。

```powershell
# 真实窗口 + seed 7（默认）
& D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 `
  "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm"

# seed 42（螺旋相位不同）
& D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 `
  "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" -- alt

# 无窗口：构建位图、打印字节数并退出（验证尺寸/燃料）
& D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 `
  "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" -- headless
```

### 授权与燃料

- `--grant-ui`：授权 `sico:script/ui@1` 能力（默认拒绝，不传则窗口创建失败）。
- `--fuel N`：运行级燃料预算。星系忙等约 `8e7` 燃料/秒，`--fuel 8000000000` ≈ 100 秒
  窗口时间（够构建位图 + 显示 + 抓帧）。
- `--cancel-after-ms N`：可选，用毫秒限制窗口存活时间，避免长跑。
- `--json`：结构化输出；正常退出打印 `galaxy seed N exited: closed`。
- 流式 hostcall 传输路径另有每次调用的流燃料预算（1M 燃料 / 64 MiB transport），
  是 runner 内部机制，不影响本演示的 8e9 运行预算。

## 截图（参考帧）

渲染器创建的 OS 窗口**从不调用 `ShowWindow`**（存在但不可见），且 **OS 标题栏为空**
（guest 的 "Sico Prism Galaxy" 是 client 区内的 text 节点，不在 OS 标题栏）。因此：

1. 启动 runner（如上面的 seed 7 命令），等约 2–3 秒让窗口出现。
2. 另开一个终端，用 `tools\show-capture.ps1` 显示并抓取 client 区：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File `
  "D:\SorftWare\Sico Prism\tools\show-capture.ps1" `
  -ProcessId <runner_pid> -Out "D:\SorftWare\Sico Prism\reference\galaxy\galaxy-default.png"
```

`show-capture.ps1` 只改变窗口可见性（`ShowWindow`）并调用
`PrintWindow(PW_CLIENTONLY | PW_RENDERFULLCONTENT)` 复制渲染器已画好的 client 区，
**不渲染任何内容**。

3. 关闭窗口（或点 `Exit` 按钮），runner 干净退出：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File `
  "D:\SorftWare\Sico Prism\tools\close-window.ps1" -ProcessId <runner_pid>
```

## 已知限制

- **v0 语言**：无浮点/三角/位运算符，全部走 `I64.checked_*`/`bit_*` 内建；无 u8
  字面量，字节只能取自 UTF-8 标量字面量的第 k 字节，故调色板 snap 到可达字节集。
- **atan2** 为八分整数近似（残差约 0.96%），臂条有极细微角度折点，无跳变。
- **下拉框**选中值文本未渲染（渲染器限制）。
- **OS 窗口**默认不可见且标题为空，截图需 `show-capture.ps1`。
- **令牌版本**：渲染器当前令牌集为 `prism-v1`（`sico-ui-renderer-d2d/src/tokens.rs`，
  取代早期 `fluent-subset-v0`，见 ADR-0018 §2）。本演示使用 `sico:script/ui@1`
  默认渲染，不经 Prism 令牌系统（后者属 `apps/converter`）。
