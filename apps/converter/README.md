# PRJ-0001: GUI 格式转换器（Prism 参考应用）

> - 编号：**PRJ-0001**（外部应用项目，独立于 `sico` 语言核心 M/STEP 序列）
> - 证据等级：`clean-room-consumer`
> - 跨仓库入口：Prism 本地 `tools/run-app.ps1` 与 `tools/test-converter.ps1` 调用同级 `../sico` 已构建二进制；主仓库不反向加载本目录

## 文件

| 文件 | 说明 |
|---|---|
| `converter.sico` | 真实 Sico 源码：`interface ImageCodec version 1` + `use pkg image_codec version 1` + `sico.ui.*` / `sico.picker.*` / `sico.fs.read` |
| `sico-lock.json` | `image_codec` v1 包锁 |
| `pkgs/image_codec.sapp` | 已打包并 dev-signed 的 `image_codec` v1 二进制（195,389 B，当前为 PNG-only 核心） |

## 当前实测状态（以源码与测试为准）

- **已接通链路**：`picker.open → fs.read → image_codec.decode_png → 16 字节 LE 宽高头 → sico.u64.from_i64 → bytes.slice → image_codec.encode_png → fs.write`，使用现有数值/字节原语；RFC-0057 保持 withdrawn。
- **自动化入口**：`-- --convert input.png output.png` 在授权根下执行同一转换函数；`-- ui-smoke` 提供有界真实窗口烟测。默认交互循环持续至 `closed`，ui@1.1 后迁移到 `wait_event`。
- **写盘边界（已升级原子写 2026-12-23）**：编码结果超过 8 MiB 在写前类型化拒绝；`sico.fs.write` 已改为同目录临时文件 + `sync_all` + `rename` 原子替换，失败路径自动清理临时文件且保留原文件。
- **JPEG↔PNG 残余**：已提交的 `image_codec.sapp` 为 PNG-only 核心；`guests/image-codec` 源码已含 `decode-jpeg`/`encode-jpeg`，待授权安装 `wasm32-unknown-unknown` 并拉取 `png`/`jpeg-decoder`/`jpeg-encoder` 后重钉 `.wasm`/`.sapp`。

## 验证命令

从 Prism 仓库根目录运行：

```powershell
.\tools\test-converter.ps1
.\tools\run-app.ps1 -App converter -Mode ui-smoke
```

单独构建本应用源码：

```powershell
& ..\sico\target\debug\sico.exe build --profile script-v0 `
  --output .\apps\converter\converter.wasm .\apps\converter\converter.sico
```
