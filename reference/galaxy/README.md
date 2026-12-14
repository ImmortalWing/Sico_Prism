# Galaxy 参考帧

本目录是 `apps/galaxy/galaxy.sico` 的参考证据帧。每张 PNG 都来自真实 Sico 源码经
真实编译器的 `script-v0` 构建产物（`galaxy.wasm`），由真实 runner 以 `--grant-ui`
创建真实 OS 窗口、真实 Direct2D 渲染器逐帧呈现，再用 `show-capture.ps1` 抓取窗口
client 区像素。脚本本身不渲染任何内容——它只改变窗口可见性并复制渲染器已经画好的 DIB。

## 帧清单

| 文件 | 生成参数 | SHA-256 | 证据等级 |
| --- | --- | --- | --- |
| `galaxy-default.png` | seed 7（无 `--` 参数，默认） | `d82c27a0c4bc9612c3de4fddc30ea4e0ee395e90181eefae6f3b508291b208dd` | runtime-verified real-window screenshot |
| `galaxy-alt-seed.png` | seed 42（`-- alt`） | `a44c62e6dc592c056f564e43be3b79453171b3b47c09f7e28342b1ea7353e058` | runtime-verified real-window screenshot |

两张图都是 **880×560**（client 区）。其中星系位图（canvas）为 **480×300**，位于
client 坐标 `(24, 92)`，即像素包围盒 `x24..503, y92..391`。这两组数值由
`bbox.js` 对 PNG 逐像素扫描测得，与 `gen_galaxy.js` 的 `W=480, H=300` 常量一致。

## 渲染模型（`tools/gen_galaxy.js`，v0 整数算术）

- **调色板**：98 项 = 32 亮度级 × 3 色相（cyan 臂 / warm 背景 / 白核）+ 2 星点
  （暗/亮）。每通道 snap 到 v0 可达字节集，暗端（0x0E..0x1F 不可达）部分色阶合并，
  实际 92 个不同颜色。
- **核球**：连续有理衰减 `core4 = 148800/(300 + r2)`（levels×16 定点，中心 31 级，
  约 r=50 处淡出），无 `r2/160` 台阶环。
- **旋臂**：二次衰减 `arm4 = 416·w²/17408²`，`w = 17408 - d`，支撑 `d < 17408`
  （约 96°），峰值 26 级，边界连续（无硬阈值）。
- **星场**：非线性格点哈希（两轮 xor-shift + 奇数乘），门 `(h3 & 4095) > 4080`，
  且仅出现在 `arm4 == 0 && core4 < 17` 的暗区；密度 0.144%（seed 7）/ 0.154%
  （seed 42），亮星约占 12%。
- **有序抖动**：4×4 Bayer 把连续强度（levels×16 定点）量化到 32 级，
  `e = (I4·2 + 2·bayer + 1) / 32`，暗背景（I4=0）保持 0 级。
- **atan2**：八分分解 + `3·y·x/(2x²+y²)` 有理近似；本轮**修正了八分映射**（原来
  `oct*8192+frac` 在交换八分扇区把角度折错，产生过 ±y 轴的竖直缝；现按各扇区
  `base ± frac` 映射），最大残差约 627 turn 单位（≈0.96%），为光滑近似误差，无跳变。

## 像素级自检（`node tools/gen_galaxy.js --selfcheck`）

| 指标 | seed 7 | seed 42 |
| --- | --- | --- |
| 调色板项数 | 98（32×3+2） | 98 |
| 星点占比 | 0.144% | 0.154% |
| 旋臂区水平相邻亮度级差 ≤ 2 | 98.28% | 97.89% |

两个 seed 均满足「星点占比 ≤ 0.4%、旋臂区相邻级差 ≤2 占比 ≥ 95%」。同 seed 两次生成
`.sico` 逐字节一致；同 seed 三次独立窗口 capture 的 PNG 逐字节一致
（SHA-256 相同），证明整帧（含 UI chrome）字节确定。

## UI 状态（两帧相同布局）

- 标题文本：`Sico Prism Galaxy`
- 副标题：seed 7 帧为 `Spiral galaxy, seed 7`，seed 42 帧为 `Spiral galaxy, seed 42`
- 进度条：`set_progress(progress, 3, 10)`，约 30% 填充
- 下拉框：已创建，选项 `Galaxy A|Galaxy B|Galaxy C`；框内选中值文本未渲染（渲染器限制）
- 按钮：`Regenerate`（主）、`Exit`（次）

## 生成命令

```powershell
# 构建（script-v0 档案；必须先删除旧 wasm 避免覆盖）
Remove-Item "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" -ErrorAction SilentlyContinue
& D:\SorftWare\sico\target\release\sico.exe build --profile script-v0 -o "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.sico"

# 重新生成源码（改模型后）：node tools/gen_galaxy.js

# seed 7（默认）
& D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe --json --grant-ui --fuel 8000000000 "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm"

# seed 42
& D:\SorftWare\sico\runner\sico-runner\target\debug\sico-runner.exe --json --grant-ui --fuel 8000000000 "D:\SorftWare\Sico Prism\apps\galaxy\galaxy.wasm" -- alt

# 抓帧：另开一个终端，等窗口出现后（约 2–3 秒）：
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\SorftWare\Sico Prism\tools\show-capture.ps1" -ProcessId <runner_pid> -Out "D:\SorftWare\Sico Prism\reference\galaxy\galaxy-default.png"
```

`--fuel 8000000000` 给足约 100 秒窗口时间；抓帧后向 runner 发 `WM_CLOSE`
（`close-window.ps1 -ProcessId <pid>`），runner 以 `galaxy seed N exited: closed` 干净退出。

## 目视检查结论

两张图均用图像读取工具逐像素目视检查，结论：

- 深色星系背景 + 中央白色亮核 + 两条青色螺旋臂（约 1.4 圈跨画布）+ 稀疏散布恒星。
- 臂条连续平滑，**无 8 级色带、无 ±y 轴竖直缝**（atan2 八分映射已修正）、臂内无白点噪点。
- seed 7 与 seed 42 的螺旋相位（twist 607 vs 642）与恒星分布明显不同。
- 无文字重叠、无意外裁切、无错误换行、无通道颠倒、无空白帧。
- 进度条、下拉框、主/次按钮、标题与副标题均按合同渲染。
- 两帧均为纯 client 区内容（`PW_CLIENTONLY | PW_RENDERFULLCONTENT`），不含 OS 标题栏。

## 已知限制

- OS 窗口标题栏不在 client 帧内；抓帧用 `PW_CLIENTONLY | PW_RENDERFULLCONTENT`，
  故 PNG 只含 client 区。
- 下拉框选中值文本未渲染（渲染器限制，不是本演示缺陷）。
- atan2 有理近似残差约 0.96%（八分边界处最明显），表现为臂条极细微的角度折点；
  属 v0 无浮点/三角的整数近似可接受误差，无跳变。
- 调色板暗端 6 个亮度级因 v0 不可达字节（0x0E..0x1F）合并，实际 92 色而非 98；
  Bayer 抖动已把残余量化铺开。
