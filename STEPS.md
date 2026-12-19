# Sico Prism 实施步骤

> 约束见 `AGENTS.md` 与 `DESIGN.md`。Prism 使用 `../sico`，主仓库不反向加载 Prism。

## 已完成

1. **Prism 基线**：prism 令牌、图片预览、converter/gallery 迁移。
2. **2a 工具**：修复退出码、package/picker/fs 参数、陈旧二进制拒绝与显式 `--show-window`；抓帧校验尺寸/DPI/双抓哈希，导出清理陈旧 BGRA。
3. **转换器**：现有数值/字节原语完成 PNG→PNG；880×560 中文布局、`ui-smoke`、run-until-closed；RFC-0057 保持 withdrawn。
4. **ui@1.1 迁移**：primary `button_role`、四事件、`wait_event`；九类 fail-closed 用例通过。
5. **设计合同**：`prism-v1.1`、16 色 parity、16 组对比度和强交互边界。

## 待完成

### 1. 应用与旧参考迁移

检查 converter/gallery 的 ui@1.1 事件和角色；旧 all-primary/同字阶图片只保留为历史限制。受影响 baseline/gallery 必须从真实输出重冻结并目视审核，README 记录主机、DPI、工具链和提交/二进制摘要。

### 2. 八张 converter 参考帧

八张真实窗口 PNG 已生成并逐张目视审核，focus ring 与 dropdown popup 可见。`reference/converter/README.md` 记录哈希、DPI、主机和二进制身份。前六张的**纯离线导出**仍待补；交互截图不替代该证据。

### 3. 最终验收

主仓库：

```powershell
.\tools\verify.ps1 -Scope ui
.\tools\verify.ps1 -Scope runner
.\tools\verify.ps1 -Scope core
.\tools\verify.ps1 -Scope docs
.\tools\verify.ps1 -Scope match
```

Prism：

```powershell
.\tools\test-run-app.ps1
.\tools\test-capture-tools.ps1
.\tools\test-converter.ps1
.\tools\verify-converter.ps1
.\tools\check-token-parity.ps1
.\tools\check-contrast.ps1
```

九用例单列为 `clean-room-consumer`。JPEG 包重钉和原子写仍是具名外部/后续合同残余，不伪造成完成。
