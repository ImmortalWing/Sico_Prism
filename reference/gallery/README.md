# Sico Prism — UI Gallery 参考帧

本目录收录由纯 Sico 源码 [`apps/gallery/gallery.sico`](../../apps/gallery/gallery.sico) 经真实 `sico.exe --profile script-v0` 编译、`sico-runner.exe --grant-ui` 运行、Direct2D/Win32 真实窗口渲染并以 `PrintWindow` 抓取的参考帧（证据等级：`clean-room-consumer`）。

- **窗口尺寸**：880 × 560（96-DPI 逻辑像素，`DESIGN.md §5.2`）
- **令牌版本**：`prism-v1`
- **渲染后端**：`sico-ui-renderer-d2d`（Direct2D + DirectWrite + Win32，`B8G8R8A8_UNORM` / `PREMULTIPLIED`）
- **目视审核**：4 张全部通过目视检查，文字垂直/水平居中、1px 按钮描边、下拉框选中值显示、6px 圆角画布、BGRA8 通道顺序与全宽进度条均无截断、重叠或通道颠倒。

## 参考帧清单

| 文件 | 尺寸 | 场景与状态 | PNG SHA-256 |
|---|---:|---|---|
| [`default.png`](./default.png) | 880×560 | 默认态：Brand Prism 棱镜标志画布，进度 2/5 (40%) | `c6340ff375bbf5d6a3fce23a0686f4af4668324c9ea2625b4e85faee311347ff` |
| [`palette.png`](./palette.png) | 880×560 | `palette`：Core Palette 8 色票网格，进度 3/5 (60%) | `21dfad3cf5f9c1610e015a922a6d51eea643f6c30842b1d1501a41ec0d337820` |
| [`states.png`](./states.png) | 880×560 | `states`：Semantic States 四象限状态卡，进度 4/5 (80%) | `2cab51278ef796977ace7392f47854b12a032b8094914df2646723db6fcdaf74` |
| [`spectrum.png`](./spectrum.png) | 880×560 | `spectrum`：Spectrum Check 8 阶色带，进度 5/5 (100% Completed) | `4f708dcd67c46c7f3b57c8cb64b51124f28d4d0d4250945888435ec8a4344ef9` |

## 预览

### Brand Prism（默认态）

![Brand Prism](./default.png)

### Core Palette（核心色板）

![Core Palette](./palette.png)

### Semantic States（语义状态）

![Semantic States](./states.png)

### Spectrum Check（色阶与通道校验）

![Spectrum Check](./spectrum.png)

## 复现命令

```powershell
.\tools\run-app.ps1 -App gallery -BuildOnly
# 以空 stdin 启动真实窗口，随后用 show-capture.ps1 / close-window.ps1 按 PID 抓帧并关闭
"" | & ..\sico\runner\sico-runner\target\debug\sico-runner.exe `
  --json --grant-ui --fuel 8000000000 .\apps\gallery\gallery.wasm -- palette
```
