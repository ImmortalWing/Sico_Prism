# Sico Prism — `prism-v1` 渲染器基线参考帧

本目录收录由 `.\tools\export-baseline.ps1` 从主仓库 `../sico` `sico-ui-renderer-d2d`（`examples/frame_digest.rs`）导出的 4 张离线 Direct2D 基线参考帧（证据等级：`internal-fixture`），已通过双独立进程 `CROSS_PROCESS_FRAME_DIGEST_OK` 逐字节一致性验证与目视审核。

- **令牌版本**：`prism-v1`
- **视觉基线**：暖灰背景 `#F5F4F0`、Prism 青 `#007C83` + 1px `#006A70` 主按钮描边、按钮与下拉框文字垂直居中、下拉框默认显示首项、图片预览 6px 圆角裁剪与等比缩放。

| 文件 | 尺寸 | 原始 BGRA 帧 SHA-256（跨进程一致） | PNG 文件 SHA-256 |
|---|---:|---|---|
| [`empty-200x120.png`](./empty-200x120.png) | 200×120 | `604e0eac9abaef11e2d5679e190ea2da91641735292946e03683fdf8a64e7412` | `0676713b68610f6efdc9e12933eb0038c787b610ae6037bc9773b1063564b0b0` |
| [`text-320x160.png`](./text-320x160.png) | 320×160 | `2988668d57c22e3bf5c2cf2f36cb5a6f0674ffa302044244a3f8aee1acbc9995` | `a0ccf60a57f5bf5bad610b9931e23f5079a8ecd1a25d5290050a84318f5df433` |
| [`controls-360x280.png`](./controls-360x280.png) | 360×280 | `2550154a56a9ddbcfc330b396c2d58ff27894312a366838be35fdc26a946d33e` | `129e0e2c128dc3901248ff892f5051eea2eacda9658c56debc943c1c5d0eb40c` |
| [`row-320x120.png`](./row-320x120.png) | 320×120 | `7226d6cdc33b47a34713022dab0f55753e5bca1f490712940b5dc6a0a555b2f4` | `9ef53f40870a1fcc59c77c967635633cae73d17f429946f28f6401ad9f4bd5b2` |

## 复现命令

```powershell
.\tools\export-baseline.ps1
```
