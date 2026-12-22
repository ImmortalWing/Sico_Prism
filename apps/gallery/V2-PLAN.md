# Sico Prism UI Gallery v2 设计蓝图（基于 `ui@2.0.0`）

> 状态：`implemented — 5 Tabs verified in apps/gallery-v2/ & reference/gallery-v2/`（独立交付，不改动冻结的 `gallery.sico` 与 `reference/gallery/` 四帧）。
> 前置确认：`../sico` `dev` 分支已具备 `sico:script/ui@2.0.0` 源级接线与 Direct2D 渲染（见 `../sico/tests/end-to-end/script-ui-2-0.sico`）。

## 1. 参考项目与借鉴点

| 参考项目 | 借鉴的核心结构 | Sico Prism v2 的取舍 |
|---|---|---|
| **WinUI 3 Gallery** | 按能力分类的桌面原生控件陈列、每页“实时交互区 + 状态回显 + 最小 API 说明” | 保留轻量单窗口与确定性布局，不引入 WinUI/WebView2 运行时 |
| **Ant Design 5.x** | 清晰的控件分组（按钮 / 输入 / 选择 / 反馈 / 容器）、克制留白与明确主次按钮层级 | 保留 Prism `prism-v2` 双主色（**陶土橘 `#C2410C` / 钴蓝 `#2563EB`**）与三材质（**云母 / 棱镜 / 磨玻璃**），弃用旧青色 `#007C83` |
| **Storybook / shadcn/ui** | 统一的多状态演示卡片（default / disabled / focus / error）、设计令牌一览 | 每个视图仍保持唯一 `primary` 主按钮，状态必须同时有文字表达 |

## 2. 现有 Gallery v1 的主要美观性问题

1. **单字阶视觉扁平**：当前标题、分区标题、正文、状态提示全部使用同字号，层次感弱。
2. **预览图模糊**：`48×32` 像素画放大到 `360×240` 后呈现明显双线性模糊，缺乏精致度。
3. **缺少分组容器与交互控件**：无 `Card`/`Divider` 分组，也未展示 `dev` 上已落地的 `Checkbox`、`Toggle`、`Slider`、`TextInput`、`Scroll`、`Tabs`。
4. **缺少完整交互闭环**：无法在一屏内同时演示输入、开关、滑块联动进度条与滚动容器。

## 3. Gallery v2 信息架构（5 个 `Tabs` 页签）

窗口建议起步尺寸：`960×640`（保持 4px 网格与 24px 窗口内边距）。

1. **总览（Overview）**
   - 品牌 `Card`：高清（至少 360×240 原始像素，杜绝小图硬拉伸）Prism 图标预览 + 产品定位 + `prism-v1.1` / `ui@2.0.0` 版本说明。
   - 快速体验 `Card`：`Toggle`（开关示例）+ `Slider`（0–100 实时联动 `Progress`）+ `Primary`/`Secondary` 按钮 + 状态回显。
2. **基础控件（Controls）**
   - 按钮组 `Card`：`primary` 主按钮、`secondary` 次按钮、`set_enabled(false)` 禁用态。
   - 选择组 `Card`：`Dropdown`（多选项下拉，验证 popup 内边距与 `select` 事件）、`Checkbox`、`Toggle`。
   - 输入与范围组 `Card`：`TextInput`（占位符 + UTF-8/中文输入 + `text-submit` 回显）、`Slider`（`0..=100`）。
3. **布局容器（Layout）**
   - 卡片与分隔 `Card`：嵌套 `Card` + `Divider` + `Row`/`Column` 间距演示（`4/8/12/16/24` px）。
   - 滚动视口 `Card`：`Scroll` 固定高度视口内放多条记录行，演示裁剪与滚动偏移。
4. **反馈与媒体（Feedback）**
   - 进度与状态 `Card`：`Progress` 三档（0% / 40% / 100%）+ 规范文案示例（`成功:` / `警告:` / `错误:`）。
   - 图片预览 `Card`：清晰预览 / 空态占位 / 失败降级文字。
5. **设计令牌（Tokens）**
   - 16 色令牌与 16 组 WCAG 对比度摘要（与 `tools/check-contrast.ps1` / `tools/check-token-parity.ps1` 口径一致）。
   - 字阶与圆角规范（`radius.control=4`、`radius.panel=6`、`control.height=32`）。

## 4. `sico:script/ui@2.0.0` 接口映射（已核对 `dev`）

直接复用现有能力，无需改编译器或 Runtime：
- 容器：`sico.ui.card(parent)`、`sico.ui.divider(parent)`、`sico.ui.scroll(parent, width, height)` + `set_scroll_offset`、`sico.ui.tabs(parent)` + `set_active_tab`
- 控件：`sico.ui.checkbox(parent, label)`、`sico.ui.toggle(parent, label)`、`sico.ui.slider(parent, min, max, value)` + `set_value`、`sico.ui.text_input(parent, placeholder)`
- 事件（`UiEventV2`）：`click` / `select` / `closed` / `focus` / `text-change` / `text-submit` / `toggle` / `slider-change` / `tab-change`

## 5. 待补的小底座缺口（可选增强，显著提升美观度）

- **字阶角色暴露**：`../sico/crates/sico-ui-renderer-d2d/src/tokens.rs` 已定义 `TextRole`（`Caption` / `Body` / `Subtitle` / `Title`，`12/14/18/24` px），但需确认是否已暴露到 `ui@2` 源级 API；一旦暴露，标题、分组标题、正文与辅助文字将立刻拉开层级。
- **高清图标资产**：用 `>= 360×240` 原始像素或独立无失真 BGRA 资产替代当前 `48×32` 像素画。
- **参考帧与验收**：v2 单独产出 `apps/gallery-v2/`（或新增目录），导出并目视审核全部 5 个 Tab 帧后再决定是否替代 v1。
