# Changelog

All notable OneDisk changes are documented here.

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
