# Lab 10模板迁移说明

2026-12-01，正式入口：Dashboard.Rmd；浏览器入口：Dashboard.html。

## 与老师模板对应

原文件来自用户提供的lab10-dashboard-20261201目录。原始Dashboard.Rmd和Dashboard_Example.Rmd保存在template_reference/lab10，未修改。正式版保留flexdashboard::flex_dashboard、orientation: rows、vertical_layout: fill、social: [wechat, menu]、source_code: embed。项目标题和内容替换为纽约房租研究，继续使用老师的一级标题分页、Row分行、三级标题图表面板结构。

原模板中的iris、汽车故障、sidebar、storyboard等是教学示例，不属于本项目内容，因此不保留示例数据和示例页。项目增加自包含HTML、离线地图、绿色CSS及浏览器联动。每位成员多行图表在fill页面内部滚动，避免将6–8张图压缩到一屏。

## Rmd中的代码

setup块包含分析函数、数据读取、样本定义、共享制图辅助函数。每张图对应的代码块包含实际的Plotly或Leaflet构建代码，并在该块中生成输出。局部变量用local({...})隔离，避免五位成员使用相同变量名互相覆盖。候选表也在自己的Rmd块中构建。不存在source外部R文件、加载图表图片或仅调用charts列表输出的路径。

HTML右上角的Source Code入口由Lab 10的source_code: embed配置提供。echo=FALSE只隐藏页面上的代码，不影响执行或源码查看。CSS与JavaScript用于样式和联动，数据来自data目录，渲染时嵌入HTML，离线打开无需运行R。

## 编辑与复现

正式修改请直接编辑Dashboard.Rmd的对应图表块。module_A至module_E原始R脚本保留为开发参考，scripts/prepare.R及原始数据继续用于重新生成data目录。参考模块与独立Rmd不会自动相互同步。

安装README中列出的R依赖后，在根目录执行rmarkdown::render("Dashboard.Rmd")。若本机PROJ路径异常，设置NYC_PROJ_DIR指向有效的PROJ数据库目录。不要提交本机绝对路径作为其他同学的默认路径。

## 数据与布局核验

迁移前备份位于项目上级目录Integration_Backups/20261201-lab10-template。37张图加1个表的数据对象需逐项匹配迁移前HTML；图数分别为A7、B8、C8、D6、E8。交互与布局核验记录位于integration_preview/20261201-lab10。

本版尚未推送远程。

## 后续B3补充（2026-12-01）

新增双面板比较同样在Rmd块中计算和绘制；B页当前9个图表组件。原37图及候选表数据保持不变。切换和复算记录见integration_preview/20261201-B3-dumbbell。PPT未修改。
