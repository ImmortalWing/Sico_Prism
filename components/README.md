# Sico Prism 分层组件架构（对标 Ant Design 5.x）

严格遵循 **「`sico` 完善基础控件，`Sico_Prism` 使用高级控件和主题」** 的两层职责划分：

## Layer 1：`sico` 基础控件（`sico:script/ui@2.0.0`，领域无关，37 个原语）

| Antd 5.x 分类 | 已完成原生原语 | 状态说明 |
|---|---|---|
| **通用 General** | `button` / `button_role`、`text` + `set_text_role(Body/Title/Subtitle/Caption/Code)` | 完整 |
| **布局 Layout** | `column`、`row`、`spacer(size)`、`divider`（水平/垂直自适应）、**`split(parent, left_w)`**（双栏骨架，80–640px） | 已补齐侧边栏双栏与垂直分割线 |
| **导航 Navigation** | `tabs` + `set_active_tab`、**`nav_list(parent, items)`** + `set_selected` | 已补齐垂直侧边导航菜单 |
| **数据录入 Data Entry** | `text_input`、`checkbox`、`toggle`、`radio_group`、`dropdown` + `set_selected`、`slider` | 完整（含三材质独立造型与物理动效） |
| **数据展示 Data Display** | `card`、`badge(label, tone)`（5 语义色）、`image_preview` + `draw_image`、`scroll` | 完整（`Table` 列对齐留作后续阶段） |
| **反馈 Feedback** | `progress` + `set_progress` | `Modal` / `Drawer` / `Toast` 浮层遮罩留作后续阶段 |
| **主题 Theme** | `set_theme(name)`（支持 `v1`/`prism-v1.1` 及双主色×三材质共 6 套 `prism-v2` 主题） | 完整（纯离线确定性） |

## Layer 2：`Sico_Prism` 高级组合控件

| 高级控件 | 组合基础原语 | 用途 |
|---|---|---|
| **AppShell** | `split` + `card` + `nav_list` + `divider` + `tabs` | 桌面端经典侧边栏 + 工作区骨架 |
| **PageHeader** | `row` + `text(Title)` + `text(Caption)` + `badge*` + `divider` | 页面顶栏与能力徽章 |
| **ThemeSwitcherBar** | `card` + `row` + `radio_group` + 垂直 `divider` + `sico.ui.set_theme` | 运行时切换双主色 × 三材质 |
| **MetricCard** | `card` + `row` + `text(Caption/Title)` + `badge` + `progress` | 指标数值与完成度摘要 |
| **AlertBanner** | `card` + `row` + `badge(Success/Warning/Error)` + `text` | 颜色 + 文字双通道状态横幅 |
| **SettingRow** | `row` + `text` + `spacer` + `toggle`/`checkbox` | 左侧说明、右侧开关的设置行 |
| **MediaPreviewCard** | `card` + `text(Subtitle)` + `image_preview` + `text(Caption)` | 等比居中图片预览 |
