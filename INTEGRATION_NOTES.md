# 2026-12-01 Lab 10模板版

最新入口为Dashboard.Rmd和Dashboard.html。迁移前后37图及1表的数值对象逐项一致。完整代码移入Rmd中的setup及对应绘图块，不再source外部R绘图脚本；使用老师模板的fill布局及嵌入源码入口。详细说明见[Lab 10迁移记录](LAB10_MIGRATION.md)。

以下为此前整合历史。

---

# 2026-11-30 Dashboard 完整整合（A–E）

入口：[Dashboard.html](Dashboard.html)。生成源码：[Dashboard.Rmd](Dashboard.Rmd)。

| 部分 | 导航标题 | 图数 | 任务内图数 |
|---|---|---:|---|
| A | Wang Taohan · 2430026200 | 7 | 2 / 2 / 3 |
| B | Wang Tenghan · 2430026201 | 8 | 4 / 2 / 2 |
| C | Zhang Jingchen · 2430026269 | 8 | 3 / 3 / 2 |
| D | Wen Wing Hang · 2430026216 | 6 | 2 / 2 / 2 |
| E | Weiye Xu · 2430026242 | 8 | 3 / 3 / 2 |

共37张正式图，另有1个E候选表。每页在老师每人6–8张图范围内。全部页面沿用统一绿色主题、图表卡片与姓名学号导航；长段说明放在模块文档中，页面保留短副标题与必要控件。

## E最新版本接入

- 来源：主分支提交 `7b2511a0ba1bdbb5e99b8176cdce1c016e04ab38`，2026-11-30，`feat(module_E): update Profiles page to 8 plots and align navbar label`。
- `module_E/visualizations.R`采用提交原文件，Git blob为 `8aff4c03246a124a331cfb5eb1f777d40711ffe3`。
- 只接入E模块代码、E页面和对应共享JavaScript增量，未使用远程总页面覆盖本机A–D。B的八图、A3第三图独行、C3联动和D署名等均保留。
- 按E提交移除额外权重滑块、`e-ranking`与`e-rank-shifts`。保留E1三图、E2三图、E3两图及候选表。
- E导航统一为 `Weiye Xu · 2430026242`，内部页面ID保留为`profiles`以保持本地链接。E3两图并排，预算控件放在左图下；PCA、边界诊断及候选表各独占一行。
- 预算和候选数控制同时更新E3两张图。候选表是固定$2,000、Top-100基准，已明确标注，不随下拉框变化。
- 设计说明、解读边界和模型对照复跑方法见 [E分析说明](module_E/ANALYSIS_NOTES.md)。提交中的完整原页面文字保存在接入快照中。
- D随后接入`f3a0e7d`最新六图，详见下方D最新版本记录。

## D最新版本接入

- 来源：`module-d-tradeoffs`分支`f3a0e7df2dc216d3ac9c6f3e69df5cd98c91f707`（2026-11-30）；远程图表源码Git blob为`4418efbab60b14346f105a21ca8adfd8f876eb48`。
- 接入D图表源码、说明及静态出图辅助脚本，保留六图2/2/2布局；未用分支中的旧总页或独立页覆盖五页Dashboard。
- D2扩展为25–250美元十档扫描，左轴三条差距分位数线，右轴配对数量柱；ECDF增加分位取样短线，D3增加尾部高亮与小时差距竖线。
- 接入时修正重复`shapes`参数、重复峰值注释、对数轴注释坐标及全天曲线轴名。最大小时差由数据计算（当前21:00），静态出图辅助脚本也采用动态标注。配对规则与原始数据未改。
- 十档扫描的40个数值（配对数和三个分位数）及两条24小时曲线与独立R参考逐项一致。地图/散点联动、图层与全页回归通过，浏览器无JavaScript报错。
- A/B/C/E源页面、全部图表数据和共享JavaScript/CSS与D接入前一致；总计38个图表/表格对象ID不变。
- 核验：[来源快照](integration_preview/20261130-D/incoming-snapshot.json)、[R计算参考](integration_preview/20261130-D/reference.json)、[数值核验](integration_preview/20261130-D/numeric-browser-check.json)、[浏览器回归](integration_preview/20261130-D/browser-check.json)、[数据回归](integration_preview/20261130-D/regression-check.json)、[D页预览](integration_preview/20261130-D/screenshots/D_Unified.png)。
- 接入前备份：项目上级目录`Integration_Backups/20261130-D-integration-223341`。本次本地整合尚未推送远程。

## 已完成核验

- 五页实际图数7、8、8、6、8，导航姓名学号正确，1280像素窗口不换行、无整页横向溢出，未发现重复ID或JavaScript报错。
- A预算与地图、B筛选及地图/月度联动、C3分区聚焦、D地图选择均通过回归检查。
- E地图/PCA选择与图层开关正常；4档预算 × 3档候选数的12组浏览器结果逐项匹配独立R计算。
- E固定候选表有216行，可搜索、过滤与翻页；分页控件完整位于可见区域。E页面截图已检查。
- 仅移除作者提交中取消的两张权重图。保留的37张图与1个表共38个数据对象与接入前一致，以上为E接入时的核验；随后D更新的变化及回归结果见D最新版本接入记录。

## 核验记录

[接入快照](integration_preview/20261130-E/incoming-snapshot.json)、[数据与A–D回归对照](integration_preview/20261130-E/regression-check.json)、[独立R计算的12组预算参考](integration_preview/20261130-E/turnover-reference.json)、[浏览器检查](integration_preview/20261130-E/browser-check.json)、[E页面截图](integration_preview/20261130-E/screenshots/E_Unified.png)。

接入前备份位于 `Integration_Backups/20261130-E-integration-215655`（项目上级目录）。本次本地整合尚未推送远程。

---

以下为之前的整合历史，不代表当前状态。

# 2026-11-30 Dashboard 统一整合（A–D）

入口：[Dashboard.html](Dashboard.html)。生成源码：[Dashboard.Rmd](Dashboard.Rmd)。

## 本次范围

按用户要求，A–D 使用 B、A、C 的既有绿色图表卡片布局：每行最多两张图，页面保留标题、短副标题和必要控件，设计理由与完整结论放在各模块说明中。E 正在由成员修改，本次不整合 E 的新版本；其原有正文、十张图、候选表和代码保持不变，仅导航统一为姓名与学号。

| 部分 | 导航标题 | 正式图数 | 本次处理 |
|---|---|---:|---|
| A | Wang Taohan · 2430026200 | 7 | 使用 main 最新代码；A3 第三图另起一行 |
| B | Wang Tenghan · 2430026201 | 8 | 保留最新气泡图、地图联动与排除042000对照，任务布局4/2/2 |
| C | Zhang Jingchen · 2430026269 | 8 | 使用 main 最新代码，保留独行地图与C3分区联动 |
| D | Wen Wing Hang · 2430026216 | 6 | 核对D独立分支最新六图，统一为短副标题、两图一行 |
| E | Weiye Xu · 2430026242 | 10（旧版，待更新） | 按用户要求暂不整合新版，不删图、不改正文与代码 |

A–D 分别为7、8、8、6张图，均落在老师要求的6–8张范围。E的图数和格式待该成员定稿后处理。

## 已完成核验

- 浏览器确认五个导航标题均为姓名与学号，1280像素窗口不换行、不造成整页横向溢出。
- A预算与普查区选择、B类别筛选与月份/地图联动、C3行政区聚焦及重置、D六图与地图联动均通过检查，无JavaScript报错。
- E原有预算和自定义权重控件可运行，页面正文及代码与整合前保持一致，仅导航标题不同。
- 39张图和1个候选表共40个数据对象与整合前逐项一致。A–D截图已检查，完整结果见下方核验文件。

## 核对的远程来源

- 仓库：`Rinnnnk/DS4073-26Fall-GroupProject`。
- 主分支最新提交：`096815b46c5eec9fa15acd0ec94be60982045c67`（2026-11-28）。A、C图表代码与该版本一致。
- D独立分支：`module-d-tradeoffs`，最新提交 `8636eec526214e4c859ff53f7c2b0f19352a28a3`。本地已包含其六图版本，并保留既有两处修复：门槛稳定性注释按实际分位数极差计算，全天小时图的纵轴不误写成仅夜间记录。
- B采用本机最新已核验八图版。E源文件仍与主分支既有版本一致，未接入新修改。

未直接用D分支的旧总Dashboard覆盖当前页面，避免回退A、B、C等成员的内容。原始数据和图表数值未改动。

## 核验文件

[远程版本记录](integration_preview/20261130-unified/remote-sources.json)、[图表数据对照](integration_preview/20261130-unified/figure-data-check.json)、[浏览器检查](integration_preview/20261130-unified/browser-check.json)、[A–D页面截图](integration_preview/20261130-unified/screenshots)。

整合前的源码、网页和说明已另存至 `../Integration_Backups/20261130-dashboard-212117/`。本次整合尚未推送远程。

---

以下为之前的整合历史，不代表当前页面的图数和布局。

# 2026-11-28 组员更新整合预览

当前入口：[Dashboard.html](Dashboard.html)，生成源码：[Dashboard.Rmd](Dashboard.Rmd)。

本次仅接入成员提交，保留各自布局、文案、配色和图表形式，未统一页面格式。尚未推送远程。

| 部分 | 采用的版本 | 保留的布局 |
|---|---|---|
| A | main 的最新上传版（截至 096815b） | 2 / 2 / 3；预算矩阵、租金负担地图与地图—散点联动 |
| B | 本机最新版本 | 4 / 2 / 3；气泡散点、夜间地图—箱线联动、042000 排除对照 |
| C | main 的最新上传版（截至 096815b） | 1 / 2 / 1 / 2 / 2；两张地图独占一行，C3 分区联动 |
| D | module-d-tradeoffs 分支 8636eec | 2 / 2 / 2；配对差距 ECDF、门槛稳定性、代表配对与小时曲线 |
| E | main 原有最新版 | 沿用原布局、聚类与偏好交互 |

## 接入时的必要修复

- A 上传的 Rmd 缺失 B 页标题分隔；恢复现有 B 页边界，保持五页独立。
- 合并共享 JavaScript 与 CSS 中的增量，保留 B 和 E 的已有交互。
- D 稳定性图误把配对数列用于“分位数变化幅度”；改为实际三个分位数的跨门槛极差。
- D 小时曲线包含全天数据，轴名改为全天举报数；删除地图文案里不适用的“grid centre”表述；到站距离明确为普查区内代表点。
- D 的姓名学号仍为上传文件的占位文字，待该成员填写。

## 核验

五页共 40 个图表，均能在浏览器离线加载。已检查 A 预算矩阵与曲线、A 地图—散点、B 筛选与双向地图联动及月度敏感性、C3 分区选择和重置、D 新六图与地图联动、E 预算与偏好选择。未发现 JavaScript 报错或重复 ID。

原始数据未在本次修改。A、C 图表源码与远程 main 相同，B 与整合前本机最新版相同，E 与远程 main 相同。

## 配色历史与当前状态

2026-11-28 曾按用户选择试用“炭灰 × 铜金”。2026-11-29 因组员 PPT 已完成，已将正式页面及 R/CSS 源码恢复为原版绿色。整合后的图表、任务、布局、交互和数据均保留。当前配色详见 THEME.md。
