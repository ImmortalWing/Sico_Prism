# Sico × Prism 开源宣传与招募短片

用 Edge 或 Chrome 双击打开 [index.html](./index.html)。网页离线绘制 49.2 秒的短片，内嵌截图，无需启动服务器。

- 点击画面或播放按钮播放、暂停。左右方向键跳转 2 秒，进度条获得焦点时使用浏览器原生步长。
- 默认跟随窗口方向。点击比例按钮后固定为所选画幅，横版 1920×1080、竖版 1080×1920。录制期间画幅锁定。
- 点击「导出视频」从头录制并下载 WebM 文件。录制时保持标签页在前台。
- 静帧可用 `?static=1&t=24.5&ratio=9x16` 预览。静帧默认横版，隐藏播放器。

## 时间轴

| 时间（秒） | 章节 | 内容 |
|---|---|---|
| 0–6.5 | 代码可靠性 | AI 生成的调用是否存在？ |
| 6.5–11.7 | 验证流程 | 查类型、核对接口、编译、运行 |
| 11.7–19.2 | 识别虚构接口 | 用 E2031 定位错误，换成 I64.checked_add |
| 19.2–27.2 | 应用与主题 | 转换器、组件库与看板。云母、棱镜、磨玻璃从 21.8 秒起依次展示。 |
| 27.2–34.7 | 运行验证 | 对照 1 + 2 的期望值与实测值 |
| 34.7–41.7 | 边界测试 | I64 最大值加一，程序走错误分支 |
| 41.7–49.2 | 开源招募 | 贡献方向与仓库链接 |

## 复核示例

在本目录运行以下命令。示例用于说明怎样发现错误，未测量模型的幻觉率。

```powershell
sico check examples/unknown.sico    # 预期 E2031，第 25 行第 9 列
sico check examples/add.sico
sico build --profile script-v0 examples/add.sico -o add.wasm
"" | sico run examples/add.sico     # 预期输出 3
"" | sico run examples/overflow.sico  # 预期 domain-error，消息 overflow，退出码 122
```

## 更新内嵌截图

`assets-data.js` 由 `build-assets.ps1` 将 `../../reference/` 下的原生参考图和 Sico 品牌素材转为 Base64 内嵌数据，确保双击 `file://` 打开也能直接导出视频：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\showcase\code-mv\build-assets.ps1
```

## 可选：转为 `.mp4`

```powershell
ffmpeg -i sico-open-source-mv-16x9.webm -c:v libx264 -pix_fmt yuv420p -crf 18 -c:a aac -b:a 192k sico-open-source-mv-16x9.mp4
```
