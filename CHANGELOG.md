# Changelog

All notable OneDisk changes are documented here.

## 0.4.1 — 2026-07-25

### 中文

- 修复大文件扫描页标题与加载状态垂直居中的布局问题，页面标题现在稳定显示在内容顶部。
- 修复增长趋势图的面积填充使用零点基线时越过图表边界、覆盖下方页面内容的问题。
- 空间占用、大文件和增长页统一使用实时扫描进度卡，显示百分比、当前路径、文件数、文件夹数和停止入口。
- 扫描中的磁盘在侧边栏同步显示紧凑进度，切换工作区后仍能持续跟踪同一个任务。
- 清理扫描改为按规则位置显示真实进度、已检查数量与当前项目，不再只显示不定进度动画。
- 补充六种语言翻译、进度回调自动化测试，以及四个主要扫描场景的运行时界面审计。

### English

- Fixed the Large Files scan layout so its title and loading state stay pinned to the top instead of drifting into the vertical center.
- Fixed the Growth area chart overflowing its plot and tinting the content below when a narrowed Y-axis excluded the zero baseline.
- Added a shared live scan card across Storage, Large Files, and Growth with percentage, current path, file and folder counts, and a stop action.
- Added compact synchronized progress to the active disk in the sidebar, keeping the same scan visible while switching workspaces.
- Replaced Cleanup's indeterminate wait state with real rule-level progress, checked-location counts, and the current item.
- Added six-language translations, progress callback tests, and runtime UI evidence for all four primary scan experiences.

## 0.4.0 — 2026-07-25

### 中文

- 将清理首页改为“系统垃圾、应用缓存、浏览器缓存、开发者缓存”四类摘要，默认只展示每类前八项，复杂路径和解释按需查看。
- 新增通用应用缓存、旧日志、诊断报告，以及 Safari、Firefox、Edge、Brave、Arc 等浏览器缓存的保守发现规则；未知缓存和浏览器缓存不默认选择。
- 新增独立“大文件”工作区，直接复用已完成的空间扫描，支持 100 MB、500 MB、1 GB、5 GB 门槛、文件类型筛选、Finder 定位和加入待处理列表。
- 新增大文件 Markdown/TXT 报告和“复制并打开 Codex”，报告包含已分配空间、逻辑大小、mtime 与安全说明。
- 清理报告新增分类字段；保护项目与测量错误继续折叠显示。
- 补充通用缓存去重、大文件分类/排行/报告和多语言目录完整性测试。

### English

- Reworked Cleanup around four concise category summaries: System Junk, Application Caches, Browser Caches, and Developer Caches. Each category shows only its first eight items until expanded.
- Added conservative discovery for application caches, old logs, diagnostics, and Safari, Firefox, Edge, Brave, and Arc caches. Unknown application and browser caches are never selected by default.
- Added a standalone Large Files workspace that reuses a completed storage scan, with 100 MB, 500 MB, 1 GB, and 5 GB thresholds, type filters, Finder reveal, and Discard Pile review.
- Added Markdown/TXT large-file reports and Copy and Open Codex, including allocated size, logical size, modification time, and safety notes.
- Added cleanup categories to reports while keeping protected paths and measurement issues collapsed by default.
- Added tests for general-cache deduplication, large-file ranking/classification/reporting, and complete localization coverage.

## 0.3.1 — 2026-07-25

### 中文

- 菜单栏默认使用四舍五入的紧凑可用空间，例如 `19G`，减少常驻宽度。
- 新增紧凑、百分比、详细和仅图标四种菜单栏样式，可从菜单栏菜单或设置中随时切换。
- 完成菜单栏样式的英语、简体中文、德语、西班牙语、法语和意大利语适配。

### English

- Made a rounded compact free-space value such as `19G` the default menu bar display.
- Added Compact, Percentage, Detailed, and Icon Only styles, selectable from the menu bar menu or Settings.
- Localized the new menu bar controls in English, Simplified Chinese, German, Spanish, French, and Italian.

## 0.3.0 — 2026-07-25

### 中文

- 重做“增长”主页：无需当前扫描即可读取历史，直接回答磁盘空间从哪里增加或减少。
- 将 APFS 整盘已用空间变化与文件夹快照可归因变化分开显示，避免把快照和可清除空间波动误归因到目录。
- 新增按净增长排序的路径榜单、增长量 Treemap、完整面包屑下钻、增加/减少切换与自定义对比基线。
- 新增开发者缓存信号：可再生成缓存提供清理入口，源码、Git 数据与个人内容显示受保护状态。
- 定时扫描固定使用用户选择的已挂载磁盘，不再从最近扫描过的任意文件夹推断目标。
- 增长报告支持复制、导出 Markdown，以及复制并打开 Codex。
- 空间、增长和清理使用各自聚焦的工具栏，减少重复入口与无效操作。
- 新增增长比较、历史聚合、定时扫描目标和报告的自动化测试。

### English

- Rebuilt Growth so saved history is useful immediately, even when no live scan is open.
- Separated APFS volume-used change from folder-snapshot attribution to avoid blaming directories for snapshot or purgeable-space fluctuations.
- Added ranked path deltas, growth-area Treemaps, breadcrumb drill-down, increase/decrease filtering, and selectable comparison baselines.
- Added developer-cache signals with cleanup entry points for regenerable data and explicit protection for source, Git, and personal content.
- Scheduled scans now stay on the user-selected mounted disk instead of inferring a target from an arbitrary recent folder scan.
- Added copy, Markdown export, and Copy and Open Codex actions for growth reports.
- Scoped toolbar actions to their relevant workspace to reduce duplicate and inactive controls.
- Added automated coverage for historical comparison, aggregation, scheduled targets, and reports.

## 0.2.0 — 2026-07-25

### 中文

- 将“清理”设为主入口，新增独立的定向缓存扫描、默认安全选择、一键移入废纸篓和清理回执。
- 新增路径边界、symlink、文件系统 identity、mtime、运行进程与受保护位置的执行前复核。
- 清理后重新扫描，并把候选名义大小与可用空间实际变化分开显示。
- 面包屑现在从物理卷根目录完整显示到当前文件夹。
- 侧边栏新增挂载磁盘列表，可直接切换扫描卷；空间、增长、清理改为标准侧边栏导航。
- 聚焦视图继续作为默认布局，保留原 Radix 全深度 Treemap/Sunburst 经典视图。
- 右侧检查器默认收起，常用操作优先，复杂详情继续放在折叠区域。
- 新增独立的清理 Markdown/TXT 报告以及“复制并打开 Codex”。
- 扩展可信开发缓存目录，同时继续保护个人数据、源码、Archives、模拟器设备、Codex 会话与废纸篓。
- 补齐英语、简体中文、德语、西班牙语、法语和意大利语。
- 发布产物升级为经过签名、公证和 Gatekeeper 校验的 Universal DMG（Apple Silicon + Intel）。

### English

- Made Cleanup the primary destination with an independent targeted cache scan, safe default selection, one-click Trash execution, and cleanup receipts.
- Added preflight validation for rule boundaries, symlinks, filesystem identity, modification age, running processes, and protected locations.
- Added post-clean rescanning and separate nominal-versus-observed space reporting.
- Breadcrumbs now begin at the physical volume root and continue to the focused folder.
- Added mounted-volume switching and standard sidebar navigation for Storage, Growth, and Cleanup.
- Kept the focused layout as default while preserving the original Radix full-depth Treemap/Sunburst Classic view.
- Made the inspector collapsed by default and kept advanced metadata behind disclosure.
- Added cleanup Markdown/TXT reports and Copy and Open Codex.
- Expanded the trusted developer-cache catalog while preserving personal data, source code, Archives, simulator devices, Codex sessions, and Trash.
- Completed English, Simplified Chinese, German, Spanish, French, and Italian localization coverage.
- Shipped a signed, notarized, Gatekeeper-validated Universal DMG for Apple Silicon and Intel Macs.
