# Sico × Prism — 纯代码动画 MV（Code-to-Video）

零依赖、纯代码渲染的 **Sico × Prism** 宣传短片（灵感来自 [`syydaniel/awesome-code-animation`](https://github.com/syydaniel/awesome-code-animation)）：**HTML5 Canvas2D + 程序化 Web Audio（124 BPM）**，所有画面、排版、雷达特效、数据图表与音轨均由代码实时生成，零外部视频模型、零 npm 安装。

## 直接播放与导出视频

1. **双击打开 [`index.html`](./index.html)**（Edge / Chrome 均可），点击底部 `▶ 播放` 即可观看并听到 124 BPM 合成电子 BGM。
2. **横竖屏切换**：点击 `📐 16:9` 在横屏（`1920×1080`，B 站 / GitHub / YouTube）与竖屏（`1080×1920`，抖音 / 视频号 / 小红书）之间一键切换。
3. **一键导出视频**：点击 `● 导出视频 (WebM)`，页面会自动隐藏控制栏、从 `00.0s` 播放至 `50.0s` 并下载包含音画同步轨道的 `sico-prism-mv-16x9.webm`（或 `9x16.webm`）。
4. **快捷键**：`Space` 播放/暂停，`←` / `→` 快退/快进 2 秒；底部也提供 7 个分镜直达按钮。

## 7 个画风分镜（共 50 秒）

| 时间 | 分镜 | 风格标签 | 核心内容（全部来自仓库真实数据/截图） |
|---|---|---|---|
| `00.0–06.0s` | 01 引言 | `KINETIC + ASCII` | 代码雨 + 故障错位文字 + 青色棱镜光束切开标题 |
| `06.0–13.5s` | 02 编译链 | `CODEX TERMINAL` | 真实 `converter.sico` 源码打字机 + 6 级 Rust 编译管线 |
| `13.5–21.0s` | 03 沙箱 | `CAPABILITY RADAR` | 默认拒绝雷达盾拦截 3 类越界请求 + 遥测数据条 |
| `21.0–28.5s` | 04 棱镜 UI | `PRISM REFRACTION` | 切回 `#F5F4F0` 亮色纸面，棱镜折射 `prism-v1.1` 令牌与 WCAG 对比度 |
| `28.5–36.5s` | 05 确定性 | `REAL D2D + SHA-256` | 真实 Gallery/Converter 截图 + 双进程 `BGRA8 SHA-256` 扫描对比 |
| `36.5–44.0s` | 06 评测 | `MANIM DATA VIZ` | `STEP-0128` 2,880 次真实 DeepSeek 调用数据（含冷启动短板） |
| `44.0–50.0s` | 07 收尾 | `MINIMALIST OUTRO` | 棱镜徽章与技术栈标签收尾 |

## 内嵌资源重生成

本目录的 `assets-data.js` 由 `build-assets.ps1` 将 `../../reference/` 下的 8 张真实 PNG 转为 Base64 内嵌数据（避免 `file://` 协议下的 Canvas 跨域污染，保证双击即可导出视频）。如未来参考帧更新，只需运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\showcase\code-mv\build-assets.ps1
```

## 可选：将导出的 `.webm` 转为 `.mp4`

如果目标平台只接受 `.mp4`，安装 FFmpeg 后可执行：

```powershell
ffmpeg -i sico-prism-mv-16x9.webm -c:v libx264 -pix_fmt yuv420p -crf 18 -c:a aac -b:a 192k sico-prism-mv-16x9.mp4
```
