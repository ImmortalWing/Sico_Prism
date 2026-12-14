# PRJ-0001: GUI 格式转换器（Prism 参考应用）

> - 编号：**PRJ-0001**（外部应用项目，独立于 `sico` 语言核心 M/STEP 序列）
> - 证据等级：`clean-room-consumer`
> - 跨仓库入口：`sico` 测试通过 `SICO_PRISM_APP_DIR`（默认自动查找同级 `../Sico_Prism/apps/converter`）加载本目录

## 文件

| 文件 | 说明 |
|---|---|
| `converter.sico` | 真实 Sico 源码：`interface ImageCodec version 1` + `use pkg image_codec version 1` + `sico.ui.*` / `sico.picker.*` / `sico.fs.read` |
| `sico-lock.json` | `image_codec` v1 包锁 |
| `pkgs/image_codec.sapp` | 已打包并 dev-signed 的 `image_codec` v1 二进制（195,389 B，当前为 PNG-only 核心） |

## 当前实测状态（以源码与测试为准）

- **已接通链路**：`picker.open → fs.read → image_codec.decode_png → 解析 16 字节 LE 宽高头 → typed status 反馈`，全路径 fail-closed（无 trap、无静默回退、无部分写文件）。
- **重编码现状**：当前 `converter.sico` 仍处于解码切片（用 `sico.bytes.at` + `I64.shl`/`I64.bit_or` 读宽高，重编码返回 typed refusal，未写输出文件）。主仓库已在 `STEP-0637` 落地 `RFC-0057` 字节/整数转换原语，后续在 Prism 主干任务中将 `converter.sico` 升级为完整布局 + 重编码 + 八类参考帧。
- **JPEG↔PNG 残余**：已提交的 `image_codec.sapp` 为 PNG-only 核心；含 JPEG 的核心包重钉属外部发布门（E2）。

## 验证命令

从同级 `../sico` 目录运行：

```powershell
.\tools\verify.ps1 -Scope ui -Filter g6_converter_pilot
```

或单独构建本应用源码：

```powershell
& ..\sico\target\release\sico.exe build --profile script-v0 `
  --output .\apps\converter\converter.wasm .\apps\converter\converter.sico
```
