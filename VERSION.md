# Final submission · 2026-12-02

The repository-root Dashboard.Rmd and its runtime/data files now match the final submission package.

- Uses the Lab10 template, with A–E preparation blocks beside their charts.
- Raw-data preparation is included in the Rmd; rebuild_data defaults to false.
- Validates PROJ coordinate conversion and searches installed databases when needed.
- CSS and JS runtime files are alongside the Rmd.
- Retains the original B interactions, E clustering/PCA/diagnostics, all 38 chart components and the candidate table.
- Removes integration-process comments while preserving method comments.
- Validated normal Knit and full raw-data rebuild without manual PROJ overrides: all 39 outputs and interaction payloads match; ten rebuilt processed files are byte-identical; 217 behavioral comparisons pass.

Earlier module/reference files remain in the repository for development history. The authoritative rendering entry point is the root Dashboard.Rmd; the final submission ZIP is distributed separately.

---

# 当前整合版本 v0.4.2

2026-12-01 · 清理B页重复构图。

- 删除气泡、箱线、地图及B3代码块中未输出的其他图表对象；每块仅构建自己的图。
- B页绘图代码从585行减为347行；去掉空行和整行注释后448行减为272行。
- 将周内小时数据、星期次数和普查区份额集中准备，移除未再使用的B1中位数/B2住宅峰值预计算；地图联动复用同一份数据。
- 保留九张图、双面板哑铃切换、所有原标注及交互，全部绘图仍在Lab 10 Rmd内。PPT未修改。
- 本版尚未推送远程。

---

# 当前整合版本 v0.4.1

2026-12-01 · B3增加五区双面板哑铃比较。

- 新增一个双面板Plotly图：8–9月夜间占比和夜间日均件数，提供包含/排除Bronx tract 042000切换。
- 五区采用相同顺序，两种情景采用相同坐标范围；日均分母分别为31和30个日历日。
- 切换仅影响新增比较图，B3原有两图保持原来明确标示的口径。
- 现有37张图及候选表数据不变；当前A7、B9、C8、D6、E8，共38个图表组件及1个表。B3新增组件含两个指标面板。
- 老师已澄清Dashboard可有更多图，PPT重点展示6–8张。本次PPT及讲稿未修改。
- 原始逐条记录和原始边界独立复算核对通过；完整浏览器回归无脚本错误。本版尚未推送远程。

---

# 当前整合版本 v0.4.0

2026-12-01 · Lab 10模板正式提交版。

- 使用老师模板的flexdashboard、rows、fill、social及source_code: embed配置。
- 37张图及候选表在各自Rmd块内生成，辅助分析与绘图函数也包含在同一Rmd中，不再source外部R代码。
- 多行成员页在fill框架内部滚动，保留五位成员导航、绿色主题、37图及交互。
- 原模板保存在template_reference/lab10，逐项迁移记录见LAB10_MIGRATION.md。
- 本版已保存本地，尚未推送GitHub。

---

# 当前整合版本 v0.3.2

2026-11-30 · A–E完整整合，接入D最新六图版本。

- D来源为`module-d-tradeoffs`分支`f3a0e7d`，保留25–250美元十档门槛扫描、配对数量右轴、ECDF分布标记、代表配对尾部高亮及小时差距竖线。
- 修正全天曲线轴名、重复图层/注释、对数轴注释位置；最大小时差标注由数据动态生成，当前为21:00。
- D保持2/2/2布局及Wen Wing Hang · 2430026216署名；A、B、C、E页面与数据保持接入前版本。
- 正式图数仍为A7、B8、C8、D6、E8，共37图及1个E候选表。核验与来源见[整合记录](INTEGRATION_NOTES.md)。
- 本次本地整合尚未推送远程。

---

# 当前整合版本 v0.3.1

2026-11-30 · A–E 完整整合版。

- 接入E最新提交 `7b2511a` 的八图版本，保留地图/PCA联动、预算与候选数切换、候选表搜索。
- 正式图数为 A7、B8、C8、D6、E8，共37张图，另有1个交互候选表。
- 五页导航统一为“姓名 · 学号”，沿用绿色主题、短副标题和每行最多两图的布局。
- E的设计解释和模型对照移至 `module_E/ANALYSIS_NOTES.md`，不改变图表数据。固定$2,000、Top-100候选表与可变预算图表分别标明口径。
- 旧权重滑块与两张额外排名图已按E提交移除，A–D最新内容保留。

---

以下为此前整合历史。

# 当前整合版本 v0.3.0

2026-11-30 · A–D 统一展示版，E等待成员更新。

- A–D 最新可用代码均已核对来源并接入。正式图数为 A7、B8、C8、D6。
- 导航统一为姓名与学号，D署名为 Wen Wing Hang · 2430026216。
- 沿用绿色主题、短标题和两图一行。A3第三图另起一行，D移除网页长段解释，完整口径保留在模块README。
- E按用户要求保留旧版内容与代码，仅统一导航标题，不整合正在修改的新版本。
- 原始数据和各图数值保持不变。详细来源和核验见 [整合记录](INTEGRATION_NOTES.md)。

---

# 当前版本 v0.2.0

2026-11-26 · 五人整合版

- A 整合 b8d0c91 提交的独立压缩包，七张图和预算覆盖滑块均已接入总页，附两例 ACS 原始字段。
- B 保留三个任务、八张图，页首署名，各任务有设计理由和数据结论。
- C 保留 caa79a8 的八图版本，第三张图按 B 页风格另起一行。
- D 恢复 4d98946 的同区同价配对分析及阈值敏感性图，其代码和正文此前被后续提交回退。六张图覆盖三个任务。
- E 保留 ab41f83 的画像、模糊边界、同预算候选变动和自定义权重，十张图和候选表全部整合。

五页沿用相同导航、图表卡片和配色，每行最多两张图。共 15 个任务、39 张图，E 附交互候选表。原始数据和共享处理流程位于 raw-events、source 和 scripts，可按 README 复跑。成员可继续在各自 module_A 至 module_E 目录优化分析和图表。
