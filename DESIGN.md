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

转换器八帧（6 张离线确定性导出 + 2 张 DPI 96 实窗抓帧）、Gallery 四帧、九类 fail-closed 用例与 Prism 规定验证全部通过并经目视审核，§1–§6 状态为“Prism v1 已实现”（§7 提案仍保持未实现）。

## 7. 后续设计提案：Ant Design 对齐与毛玻璃

> 状态：提案，未实现；不改变当前 `prism-v1.1` 令牌、对比度或参考帧。落地需新 ADR/RFC、STEP、渲染能力和语料重冻结。

- **控件方向**：参考 Ant Design 5.x 的分类、24/32/40px 尺寸档和 default/hover/active/focus/disabled 状态模型。优先补 `text_input`、checkbox、toggle、slider、card、tabs、scroll，再按真实消费者扩 divider/tag/alert/tooltip/table；保留 Prism 青色品牌，不复制 Ant 蓝色主题。
- **目标版本**：`prism-v2-glass`。目标控件圆角 6px、面板 8px；几何变化须整体重冻结布局、命中和帧。
- **毛玻璃**：仅用于卡片、浮层、模态和工具栏，由半透明填充、背景模糊、边缘高光和分层阴影组成。拟议模糊 8/16/24px，soft tint `rgba(255,255,255,0.62)`，strong tint `rgba(255,255,255,0.82)`。
- **确定性**：模糊只能作用于 UI 树显式提供的冻结背景，不读取桌面壁纸、系统主题、区域、实时 DPI 或时钟。不支持模糊的后端使用不透明 surface + 边框，禁止伪玻璃。
- **可访问性**：合成后再测 WCAG；主按钮保持不透明 accent，状态仍需文字/图标。当前渲染器 alpha 恒为 1 且无背景模糊，不能宣称该主题已交付。
- **顺序**：合同受理 → 交互/P1 控件 → alpha/模糊管线 → 几何与对比度重冻结 → 八帧重导出和目视审核。
