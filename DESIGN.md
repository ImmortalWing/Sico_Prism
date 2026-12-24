# Sico Prism 设计合同

> Prism v1 已实现（§1–§6） · 2026-12-19 · 渲染令牌 `prism-v1.1`（§7 为后续提案，未实现）

## 1. 首版范围

Windows x64 单窗口工具；文本、主/次按钮、下拉、图片预览、进度及行列布局。格式转换器是首个真实消费者。U3 控件和动效归 v1.1+。

首版文本角色/语义色尚未进入核心合同：应用使用 body 单字阶、留白和 `成功:`/`失败:`/`错误:` 等文字表达状态。长路径由 guest 确定性中间省略，完整路径留在详情文本。

## 2. 品牌与文案

产品名 **Sico Prism**，简称 **Prism**。视觉关键词：清醒、精密、克制、温暖、原生。按钮写具体动作，如 `选择图片`、`开始转换`、`保存结果`；状态同时给出结果和下一步，不只靠颜色。

## 3. 色彩与对比度

### 3.1 令牌

| 令牌 | 值 | 用途 |
|---|---|---|
| `color.background` | `#F5F4F0` | 窗口底色 |
| `color.surface` | `#FFFFFF` | 工作区/控件表面 |
| `color.surface-subtle` | `#ECEBE6` | 禁用、轨道、悬停 |
| `color.text-primary` | `#1D232A` | 主文字 |
| `color.text-secondary` | `#56616C` | 次要/禁用文字 |
| `color.border` | `#C9CDD0` | 装饰分隔 |
| `color.border-strong` | `#858B91` | 交互控件/预览关键边界 |
| `color.accent` | `#007C83` | 主按钮、焦点 |
| `color.accent-border` | `#006A70` | 主按钮边界 |
| `color.accent-hover` | `#006A70` | 主按钮悬停 |
| `color.accent-pressed` | `#00585E` | 主按钮按下 |
| `color.accent-highlight` | `#18B7B0` | 仅装饰高光 |
| `color.on-accent` | `#FFFFFF` | accent 上文字 |
| `color.warning` | `#8A4B00` | 警告 |
| `color.error` | `#B3261E` | 错误 |
| `color.success` | `#237A57` | 成功 |

实现真源为 `../sico/crates/sico-ui-renderer-d2d/src/tokens.rs`；`tools/check-token-parity.ps1` 检查共享值。

### 3.2 对比度

七组文字基线：14.39、5.74、4.99、4.53、6.18、5.94、4.78。普通文字 ≥4.5:1，关键图形边界 ≥3.0:1。`border-strong` 对 background/surface 为 3.13/3.44；`on-accent` 对 hover/pressed 为 6.37/8.21；`text-secondary` 对 surface-subtle 为 5.30。

`accent/surface-subtle` 禁止作为普通文字；装饰性 border/accent-highlight 不承担关键识别。`tools/check-contrast.ps1` 冻结 16 组检查。

## 4. 字体、几何与布局

- 当前渲染请求 `Segoe UI Variable` + `en-us`，CJK 走 DirectWrite 系统回退；视觉证据必须记录主机和 DPI，不宣称跨主机字体一致。
- 4px 网格；间距 4/8/16/20/24/32，控件高 32，窗口内边距 24，按钮最小宽 80。
- `radius.control=4`、`radius.panel=6`、普通边界 1px、焦点环 2px 且外偏移 2px。
- 转换器从 880×560 起步，按标题区 → 工作区 → 状态/动作区排列；一个视图只有一个主动作，主操作在动作区右侧。

## 5. 组件状态

- 主按钮：accent 填充、on-accent 文字、accent-border；次按钮：surface、text-primary、border-strong。
- 禁用：surface-subtle + text-secondary，不可激活且 Tab 跳过；不用实时 alpha 混合。
- 焦点：accent 2px 环，仅宿主呈现层。
- 下拉：32px 行高、12px 水平内边距；popup 限制在客户区，悬停用 surface-subtle，选中呈现用 accent/on-accent。
- 图片预览：6px 圆角、强边界、等比居中，不拉伸；解码失败保留区域并显示文字。
- 进度：4px 高，surface-subtle 轨道 + accent 已完成部分，同时有文字状态。

## 6. 转换器参考帧与证据

`reference/converter/` 必须包含：`empty.png`、`ready.png`、`progress.png`、`success.png`、`error.png`、`narrow-long-path.png`、`focus.png`、`dropdown.png` 和 README。

前六张使用离线确定性证据；focus/dropdown 使用固定 DPI、关闭动效、两次哈希一致的交互抓帧。每张都须来自真实 Sico 源码/后端并目视检查重叠、裁切、换行、通道、焦点和状态含义。README 记录尺寸、状态、命令、SHA-256、主机、DPI、工具链和二进制身份。

转换器八帧（6 张离线确定性导出 + 2 张 DPI 96 实窗抓帧）、Gallery 四帧、九类 fail-closed 用例与 Prism 规定验证全部通过并经目视审核，§1–§6 状态为“Prism v1 已实现”。

## 7. `prism-v2` 双主色与三材质系统

> v1.1 保留转换器和旧画廊基线。Gallery v2 已有云母、棱镜和磨玻璃离屏参考帧。Data Viewer 覆盖云母与棱镜。Direct2D 在应用内生成确定性背景，磨玻璃使用该背景的模糊副本，未采集桌面。

### 7.1 弃用青色，确立双主色家族（Accent × 2）

青色 `#007C83` 视觉偏旧，自 `prism-v2` 起不再作为默认品牌方向，改为**两套独立且通过 WCAG AA 校验的主色**（正交于材质层，可自由组合）：

| 主题色 | `accent` | `hover` | `pressed` | `highlight` | 推荐底色 `background` | `on-accent` / `accent` | `accent` / `bg` | `text-primary` / `bg` | `border-strong` / `bg` |
|---|---|---|---|---|---|---|---|---|---|
| **Terracotta 陶土橘**（暖调） | `#C2410C` | `#9A3412` | `#7C2D12` | `#FB923C` | `#F8F6F2` | 5.18:1 | 4.80:1 | 14.67:1 | 3.19:1 |
| **Cobalt 钴蓝**（冷调） | `#2563EB` | `#1D4ED8` | `#1E40AF` | `#60A5FA` | `#F6F8FA` | 5.17:1 | 4.85:1 | 14.88:1 | 3.23:1 |

- `accent-hover` 与 `accent-pressed` 对 `#FFFFFF` 分别为：陶土橘 **7.31:1 / 9.37:1**；钴蓝 **6.70:1 / 8.72:1**。
- 普通文字维持 ≥4.5:1，关键交互边界维持 ≥3.0:1；状态语义色（`success`/`warning`/`error`）独立保留且必须配合文字表达。

### 7.2 三套正交材质主题（Material × 3）

1. **Mica（云母）**：低饱和纸感/冷灰微层叠底色 + 细腻 1px 描边 + 克制层次对比；可**纯离线确定性**渲染（不读桌面壁纸、系统主题或实时时钟）。
2. **Prism（棱镜）**：纯白高清晰卡片 + 几何分隔线 + 极克制的陶土橘/钴蓝边缘高光；可**纯离线确定性**渲染。
3. **Glass（磨玻璃 / Frosted Glass）**：仅用于卡片、浮层、模态和工具栏，由半透明填充（soft `rgba(255,255,255,0.62)` / strong `rgba(255,255,255,0.82)`）、背景模糊（`8/16/24px`）、边缘高光与分层阴影组成。
   - **确定性约束**：模糊只能作用于 UI 树显式提供的冻结背景，禁止读取桌面壁纸、系统主题、区域、实时 DPI 或时钟。
   - **降级诚实性**：不支持 alpha/模糊的后端必须降级为不透明 surface + 边框，禁止伪玻璃。

### 7.3 控件与圆角方向

- 参考 Ant Design 5.x / WinUI 3 Gallery 的分类、24/32/40px 尺寸档和 default/hover/active/focus/disabled 状态模型。
- 控件目标圆角 6px、面板 8px；几何与颜色变化须整体重冻结布局、命中与参考帧。

### 7.4 交互动效计划（待实现）

先在 Gallery v2 验收，随后复用到数据看板。以下时长为首轮试验值，尚未作为发布承诺。

| 顺序 | 触发 | 视觉反馈 | 验收重点 |
|---|---|---|---|
| P0 · Tab | 点击页签或用键盘切换页签 | 选中线在 140 ms 内滑向新页签。 | 只播放 Tab 动效，重复选中当前页签不重播。 |
| P0 · 侧边栏 | 点击导航项或用键盘切换导航项 | 高亮背景在 140 ms 内移至新选项。 | 只播放侧边栏动效，连续切换以最后一次选择为准。 |
| P1 · 表单 | 切换开关、复选框或单选项，拖动滑块 | 开关圆点平移，勾选标记淡入，滑块按下时强调滑钮。目标 90–140 ms。 | 拖动时数值和位置跟手，松开后不回跳。禁用控件无按下反馈。 |
| P2 · 浮层与状态 | 展开菜单、打开对话框、更新进度 | 浮层轻微淡入，收起时恢复焦点。进度条只补间已确认的数值，目标 120–180 ms。 | 关闭后不拦截点击，取消与错误立即可见，进度不超过真实值。 |

实施时遵守以下约束。

- 由原生窗口呈现层维护过渡。选择、布局、命中和焦点立即切到新状态，动画不额外向应用发送事件。Tab 与侧边栏各自维护过渡状态，互不触发动效，也无需等待对方完成。
- 快速反向切换从当前显示位置继续。调整窗口尺寸、切换材质或移除控件后丢弃失效目标。重绘与动效帧使用同一个主题，保持文字清晰和焦点环可见。
- 沿用三种材质的动效配置。云母平缓，棱镜更短促，磨玻璃仅在装饰元素上试验轻微回弹。系统要求减少动效、显式关闭动画和离屏导出时直接呈现终态。
- 回归覆盖鼠标、键盘、快速连点、关闭动效和空闲等待。分别检查两种主色与三种材质，记录真窗口起点、中间态、终态和事件次数。空闲时停止请求动画帧，不以轮询消耗应用的执行预算。
