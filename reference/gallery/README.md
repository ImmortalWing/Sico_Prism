# Sico Prism — UI Gallery 参考帧

本目录收录由纯 Sico 源码 [`apps/gallery/gallery.sico`](../../apps/gallery/gallery.sico) 经真实 `sico.exe --profile script-v0` 编译、`sico-runner.exe --grant-ui` 运行与 `sico-ui-renderer-d2d` Direct2D/Win32 后端渲染的参考帧（证据等级：`clean-room-consumer`）。

- **窗口尺寸**：880 × 560（DPI `96` 逻辑像素，`DESIGN.md §4`）
- **令牌版本**：`prism-v1.1`（`BORDER_STRONG=#858B91`）
- **证据主机**：`SUNPC`（Windows x64）
- **核心提交**：`fdee8d86eabf8b68fc83ed6c7b53f059bbefeb84`（含 `../sico` 本地 M28 动效与指针跟踪工作区改动）
- **编译器身份（`sico.exe`）**：工具链 `1.100.0-x86_64-pc-windows-gnu`
  - 导出脚本使用 `target\debug\sico.exe` SHA-256：`d742e91a5689c829ed8167849046fc26d6ddfb9d522f9b86f4c13dfac3c8ce4c`
  - 对应 `target\release\sico.exe` SHA-256：`d975919b3873d35883a4174af38fd27f0eeb1e4447eadcbda9f547202238c83e`
- **运行器身份（`sico-runner.exe`）**：工具链 `1.100.0-x86_64-pc-windows-msvc`
  - `runner\sico-runner\target\debug\sico-runner.exe` SHA-256：`7545306ed1d59c1960dc1a476ef6ed7835170898b21500ef5c24c262ad5bf191`
- **生成与核验方式**：每张帧均通过双进程无头 `sico-runner --json --grant-ui --fuel 8000000000 --dump-frame <path> ... -- --dump <mode>` 验证 BGRA8 逐字节一致，并同步以 `--show-window --disable-motion` 启动真实窗口经 `tools/show-capture.ps1` 在 DPI `96` 下以 `PrintWindow` 抓取核对（`window_match=true`，真实窗口截图与离线导出 PNG 逐字节一致）。

## 参考帧清单

| 文件 | 尺寸 | 场景与状态 | DPI | 双进程一致 | 实窗一致性 | BGRA8 SHA-256 | PNG SHA-256 |
|---|---:|---|---:|---|---|---|---|
| [`default.png`](./default.png) | 880×560 | 默认态：Brand Prism 棱镜标志画布，进度 2/5 (40%) | 96 | true | true | `8b63c1d05a6dcdb61fa128af8c70dd0098feb5d904b49981db49df36e579692c` | `26045c5f45d2e6556506642e067dac3902824fef44e36074ac1b0ab20417eff5` |
| [`palette.png`](./palette.png) | 880×560 | `palette`：Core Palette 8 色票网格，进度 3/5 (60%) | 96 | true | true | `36c6a955a3466c2b170ff5030c977b4ed952ebb8f433aff7fd0a6c8a9461fe8b` | `20aeccd98e20c60542eb3a0e1da320f3e650f33ac03e658e3423f4cdd106e82f` |
| [`states.png`](./states.png) | 880×560 | `states`：Semantic States 四象限状态卡，进度 4/5 (80%) | 96 | true | true | `33b4696478157943008355f282f852413a2c4c52f24017369a06dd5ec09cd9c4` | `ca9953a3eb969c847685ee2f14821e650f46d7a7baa5b02354e84f05c87d4fa` |
| [`spectrum.png`](./spectrum.png) | 880×560 | `spectrum`：Spectrum Check 8 阶色带，进度 5/5 (100% Completed) | 96 | true | true | `cd1a3a8370dd1c1bca8e34e164f5714922d021386e5ef2811eae09f124f2564c` | `6700f58710f6f16a7a55d5acda7032870bc9eadec10e4fdace9047c61adc3db1` |

## 目视审核结论

4 张 PNG 均经 `read_file` 在 880×560 分辨率逐张目视检查通过：
- **版式与排版**：中英文标题（含 `[Token: prism-v1.1]`）、说明文本、下拉框文本与底部控件清单均清晰可读，无重叠、无意外裁切、无错误换行。
- **主/次按钮层次**：`Complete` 按钮使用 `ui_role.primary`（`#007C83` 填充 + 白色文字），其余 6 个按钮（`Prism` / `Palette` / `States` / `Ramp` / `+20%` / `Reset`）均使用 `ui_role.secondary`（`#FFFFFF` 填充 + `#858B91` 强边框 + 深色文字），视觉优先级明确。
- **BGRA8 通道顺序与画布**：`default` 棱镜折射线（高光青/白/成功绿）、`palette` 8 色票、`states` 四象限（Teal/Success/Warning/Error）与 `spectrum` 8 阶色带均颜色准确、无红蓝通道颠倒，6px 圆角裁剪与强边框完整，进度条 40%/60%/80%/100% 填充与文字状态一致。

## 复现命令

```powershell
# 一键导出 4 张参考帧并执行双进程离线一致性 + 实窗 DPI 96 核验
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\export-gallery.ps1

# 仅编译或打开单视图真实窗口（例如 palette）
.\tools\run-app.ps1 -App gallery -BuildOnly
.\tools\run-app.ps1 -App gallery -Mode palette
```
