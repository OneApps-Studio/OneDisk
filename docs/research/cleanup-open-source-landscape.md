# OneDisk 清理、大文件发现与开源项目整合研究

> 调研日期：2026-07-25
> 目标：在 OneDisk 继续以 MIT 发布的前提下，扩大通用清理、潜在可回收空间和大文件发现能力。
> 方法：只核对项目自己的仓库、源码、README、LICENSE 与官方产品文档。许可判断是工程筛选建议，不构成法律意见。

## 结论先行

用户对当前版本的判断成立：OneDisk 已有的清理页安全边界不错，但能力面偏窄，主要是开发者缓存清单，还没有形成一款完整电脑清理工具应有的三层结构：

1. **低风险、一键可清理**：已知可再生成缓存、达到年龄门槛的日志和诊断报告。
2. **可回收但需要确认**：浏览器缓存、项目构建产物、安装包、应用残留、Docker/模拟器等需要上下文验证的内容。
3. **只发现、不自动选择**：大文件、旧下载、重复文件、个人媒体、Archives、备份和未知数据。

不建议 fork 或把另一个完整清理器嵌入 OneDisk。现有成熟项目要么是 GPL/专有许可，要么与 OneDisk 的原生扫描树重复；即使许可兼容，整体合并也会引入另一套扫描、状态和删除模型。最合适的做法是：

- 继续使用 OneDisk 自己的 Swift 扫描树、增长快照和安全删除引擎。
- **代码层**只选择性适配 BSD/MIT 来源的小组件或规则模型，以 Mac Sai 为主要来源。
- **产品和规则层**借鉴 Mole、Pearcleaner、GrandPerspective、OmniDiskSweeper，但独立实现，不复制源码。
- “大文件排行”直接从已有 `ScanSnapshot/FileTreeStore` 生成，不再进行第二次全盘扫描。

## OneDisk 当前基线与缺口

当前 `CleanupCatalog` 有 18 个会测量的规则，集中在 Xcode、CoreSimulator 日志、npm/pnpm/yarn、Homebrew、Cargo、pip、Gradle、SwiftPM、CocoaPods、Codex、Cursor、Chrome cache 和 Playwright；另有 14 个保护规则。当前实现已经具备几项应继续保留的优点：

- 只扫描明确声明的路径，不把任意 `~/Library` 内容当垃圾。
- 不跟随符号链接、不跨卷，按 allocated size 计量并去重硬链接。
- 删除前重新验证路径和文件身份，默认移到废纸篓。
- 权限失败和不完整扫描作为问题报告，不拿旧大小冒充本次结果。
- 清理后区分估算大小与 APFS/`df` 可证实的真实空间变化。

但当前确实缺少：

- 通用用户缓存、旧日志、诊断/崩溃报告等基础电脑清理类别。
- 应用残留、安装包、旧下载、失效项目产物等“潜在可清理”发现。
- 独立的全局大文件榜、类型/年龄/路径筛选和 Top N。
- 重复文件发现。
- 将大量逐条路径和解释折叠为简洁分类摘要的交互。

现有文件浏览器可以按当前目录大小排序，也能搜索整个快照，但没有“空查询时对整个快照生成最大的 N 个文件”的专用视图。因此用户所说的“大文件搜索/排行”并没有被当前功能真正覆盖。

## 许可与技术适配总表

| 项目 | 当前许可与实现 | 能否复制代码进 MIT OneDisk | 最适合 OneDisk 的用途 |
|---|---|---:|---|
| [Mac Sai](https://github.com/iliyami/MacSai/tree/4cb110b0f57d4a7cf32a9cfd7fa44450e47ecead) | BSD-3-Clause；Swift 6 / SwiftUI / SwiftPM | **可以**，保留 BSD 通知 | 通用清理分类、风险模型、大文件与重复文件的纯逻辑、安全测试 |
| [PureMac](https://github.com/momenbasel/PureMac/tree/376b2380b0bffe7d614258731a58732ed65d563b) | MIT；Swift/SwiftUI | **可以**，保留 MIT 通知 | 动态用户 cache、应用残留、FDA 权限流程和允许根目录模型 |
| [ClearDisk](https://github.com/bysiber/cleardisk/tree/ec3855215b49b520d776db0908af35cade4ef439) | MIT；Swift/SwiftUI | **可以**，但不建议直接搬架构 | 开发工具路径词典、菜单栏/风险标签和项目产物 UX 检查表 |
| [gdu](https://github.com/dundee/gdu/tree/fe605ecd9ad0e0f1c7ba84131ddfa1c83c52406f) | MIT；Go | 法律上可以；架构上不建议直接嵌入 | Top N、mtime/类型过滤、快照导入导出、扫描性能基准 |
| [ncdu](https://code.blicky.net/yorhel/ncdu/src/commit/1b3d0a670e730b338de6b716e2a60cf86351e44b) | MIT；稳定版 Zig，LTS 版 C | 法律上可以；不适合作为 macOS 主扫描器 | 只读旧快照、错误/排除标记、allocated/apparent size 数据格式 |
| [Pearcleaner](https://github.com/alienator88/Pearcleaner/tree/7724df7111bff82ae243301cf701992ef05ecf19) | Apache-2.0 + Commons Clause；Swift/SwiftUI | **不采用**；禁售条款会限制 OneDisk | 仅借鉴应用残留关联、文件筛选、废纸篓撤销交互 |
| [Mole](https://github.com/tw93/Mole/tree/cf7c831d1fbab2c21cf6961920542718e44273f9) | **当前为 GPL-3.0**；Shell + Go | **不采用**；不能让 OneDisk 继续只按 MIT 分发 | 清理分类、dry-run、白名单、操作历史、安装包与大文件 UX |
| [DevCleaner](https://github.com/vashpan/xcode-dev-cleaner/tree/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2) | GPL-3.0；Swift/AppKit | **不采用** | 仅借鉴 Device Support 最新版本保护和 Archives 默认不选 |
| [Cleaner for Xcode](https://github.com/waylybaye/XcodeCleaner-SwiftUI/tree/4e9455484a8625f442593dce67da40692f76d3a0) | 自定义许可；SwiftUI | **不采用**；README 禁止分发衍生二进制 | 仅借鉴 Xcode 数据分组和风险提示 |
| [GrandPerspective](https://sourceforge.net/p/grandperspectiv/source/ci/master/tree/) | GPL-2.0；Objective-C/XIB | **不采用** | treemap 聚焦、Refresh/Rescan、扫描结果只读与删除警告 |
| [OmniDiskSweeper](https://www.omnigroup.com/more/) | 专有免费软件；无公开源码 | **不能采用** | 仅借鉴逐级大小排序和 Open/Reveal/Trash 主操作 |

### 许可边界必须写进工程规则

- MIT、BSD-3-Clause 代码可以选择性复用，但要在源文件和 `THIRD_PARTY_NOTICES.md` 保留版权与许可证文本。
- GPL-2.0/GPL-3.0 代码若复制进 OneDisk，不能继续把衍生整体只按 MIT 发布。
- Pearcleaner 的 Commons Clause 和 Cleaner for Xcode 的禁止二进制分发条款都不符合 OneDisk 想保留的自由发布和未来选择。
- “免费”不等于“开源”。OmniDiskSweeper 的官方 EULA 明确把软件定义为专有数据，不能从产品可下载推导出代码复用权。
- 可以独立实现常见产品行为和文件系统事实，但不要逐行改写 GPL/专有项目的实现，也不要整表复制其独特规则库。

## 各项目值得借鉴的部分

### Mac Sai：最合适的代码级来源

Mac Sai 是当前候选中与 OneDisk 最匹配的许可和技术栈：BSD-3-Clause、macOS 14+、Swift 6、SwiftUI，并把核心模型放在独立 `MacCleanKit`。OneDisk 已经从固定提交适配过它的 `SafetyGuard` 和一部分开发缓存分类，继续在同一来源上扩展比再引入一套完整框架更可维护。

值得评估后选择性适配：

- [`SystemJunkModule`](https://github.com/iliyami/MacSai/blob/4cb110b0f57d4a7cf32a9cfd7fa44450e47ecead/Sources/MacClean/Modules/SystemJunk/SystemJunkModule.swift)：把通用缓存、日志、失效偏好设置、登录项、旧更新、磁盘映像、包管理器、IDE 和 AI 工具拆成独立类别。
- [`LargeOldFilesModule`](https://github.com/iliyami/MacSai/blob/4cb110b0f57d4a7cf32a9cfd7fa44450e47ecead/Sources/MacClean/Modules/LargeOldFiles/LargeOldFilesModule.swift)：大文件/旧文件永远不自动选择，也不计入“一键垃圾”标题数。
- [`DuplicateDetection`](https://github.com/iliyami/MacSai/blob/4cb110b0f57d4a7cf32a9cfd7fa44450e47ecead/Sources/MacCleanKit/DuplicateDetection.swift)：按大小、部分 SHA-256、完整 SHA-256、inode 去重的分阶段纯逻辑，并始终保留一份原件。
- [`SafetyGuard`](https://github.com/iliyami/MacSai/blob/4cb110b0f57d4a7cf32a9cfd7fa44450e47ecead/Sources/MacCleanKit/SafetyGuard.swift) 及其[测试](https://github.com/iliyami/MacSai/tree/4cb110b0f57d4a7cf32a9cfd7fa44450e47ecead/Tests)：继续补充 OneDisk 的路径、symlink、受保护应用和边界测试。

不能把 Mac Sai 的类别名等同于安全结论。例如应用语言瘦身、Universal Binary thinning、Mail 附件和 Trash 都不是默认一键清理项；每条规则仍要按 OneDisk 更保守的策略重新定级。

### PureMac：可复用，但只挑小模块

PureMac 是 MIT、原生 SwiftUI，覆盖动态 `~/Library/Caches`、应用卸载/残留、通用日志、安装痕迹和大文件。[README](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/README.md) 公开说明其 Trash-only、允许根目录、symlink 重验和 Full Disk Access 流程；具体边界位于 [`CleaningEngine.swift`](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Services/CleaningEngine.swift) 与 [`ScanEngine.swift`](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Services/ScanEngine.swift)。

可借鉴：

- `~/Library/Caches` 一级目录动态发现，而不是只认识少数应用。
- installed app / bundle ID 与残留路径关联。
- 普通删除和管理员操作使用不同、后者更窄的允许根目录。
- FDA 权限不足时不制造“已清理”的假成功，并在授权后重新测量。

但仓库始于 2026 年，仍较新；不能把整个扫描器当成已经充分验证的成熟依赖。尤其不能把整个 `~/Library/Caches`、`/Library/Caches` 或 Mail 附件默认全选。

### ClearDisk：路径词典丰富，架构不适合直接搬

ClearDisk 是 MIT、macOS 14+、SwiftUI，README 列出 63 类开发缓存、23 种项目产物、风险级别、Xcode 进程检测、大文件和存储预测。[官方 README](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/README.md) 可用作开发者路径覆盖检查表。

不过当前生产代码高度集中在几个大 Swift 文件，扫描、历史、清理和 UI 状态耦合，缺少与其规则规模相称的独立测试结构。OneDisk 不应复制这套架构；可只核对尚未覆盖的工具种类，再用 `CleanupRule`、进程守卫和测试重新实现。

### Pearcleaner：原生交互优秀，但许可和规则风险不适合整合

Pearcleaner 覆盖应用卸载、孤儿残留、通用文件搜索、Homebrew/PKG/插件/服务和 Finder 扩展；[功能表](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/README.md#L51-L69) 与 [`AppPathsFetch.swift`](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/Pearcleaner/Logic/AppPathsFetch.swift) 展示了 bundle ID、名称、team ID、entitlements、container metadata 的关联方式。

其 [`UndoManager.swift`](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/Pearcleaner/Logic/UndoManager.swift#L22-L226) 把一次删除分组移动到废纸篓、保存原路径映射并支持持久化撤销，这是很好的产品交互参考。

不能直接采用的原因：

- [许可证](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/LICENSE.md#L1-L16) 是 Apache-2.0 + Commons Clause，不是无附加限制的开源许可。
- README 明确项目暂停维护。
- 开发环境页面包含 Archives、UserData、整个 `.nvm`、`.cargo` 等并非全部可再生成的目录，不能把其清单原样变成“一键清理”。

### Mole：产品规则最全面，但当前已是 GPL-3.0

Mole 的当前 [`README`](https://github.com/tw93/Mole/blob/cf7c831d1fbab2c21cf6961920542718e44273f9/README.md#L375-L377) 和 [`LICENSE`](https://github.com/tw93/Mole/blob/cf7c831d1fbab2c21cf6961920542718e44273f9/LICENSE) 都是 GPL-3.0。网上旧结果可能仍写 MIT，不能据此复制代码。

只适合作为独立实现的产品规格参考：

- [`lib/clean`](https://github.com/tw93/Mole/tree/cf7c831d1fbab2c21cf6961920542718e44273f9/lib/clean) 的通用缓存、日志、浏览器、开发工具分类。
- [`installer.sh`](https://github.com/tw93/Mole/blob/cf7c831d1fbab2c21cf6961920542718e44273f9/bin/installer.sh) 的 dmg/pkg/mpkg/iso/xip 与安装型 zip 发现思路。
- [`cmd/analyze`](https://github.com/tw93/Mole/tree/cf7c831d1fbab2c21cf6961920542718e44273f9/cmd/analyze) 的 Top 20 大文件、Finder/预览/移到废纸篓和 Overview insights。
- [`SECURITY_DESIGN.md`](https://github.com/tw93/Mole/blob/cf7c831d1fbab2c21cf6961920542718e44273f9/docs/SECURITY_DESIGN.md) 的 dry-run、白名单、操作日志、路径拒绝和失败不降级为永久删除。

Mole 的批处理清理不全是 Trash，且文档明确承认自选路径边界。因此 OneDisk 应借鉴其“发现面”和安全 UX，而不是执行命令或源码。

### Cleaner for Xcode 与 DevCleaner：只借鉴 Xcode 保护规则

Cleaner for Xcode 的 SwiftUI 版本按 Device Support、CoreSimulator、Preview、DerivedData、Archives 和 dyld cache 分组，删除使用 `FileManager.trashItem`。但其 [README License](https://github.com/waylybaye/XcodeCleaner-SwiftUI/blob/4e9455484a8625f442593dce67da40692f76d3a0/README.md#L30-L46) 禁止分发原版或修改版二进制，因此不能复制到 OneDisk。

DevCleaner 是 GPL-3.0，README 还明确警告它依赖 Xcode 未公开目录结构并建议备份。[官方类别说明](https://github.com/vashpan/xcode-dev-cleaner/blob/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2/README.md#what-devcleaner-could-actually-clean) 值得独立重写的只有：

- Device Support 默认保留每个平台最新版本。
- Archives 默认不选。
- 清理前检测 Xcode 是否运行。
- 对无法恢复的操作提供 dry-run 和明确警告。

CoreSimulator 设备仍应优先使用 `xcrun simctl` 官方命令；不直接删除内部目录。

### gdu 与 ncdu：适合做扫描基准，不宜成为 OneDisk 的主引擎

gdu 是 MIT、Go，支持并行 SSD 扫描、Top N、mtime 和类型过滤、JSON 导入导出、SQLite/BadgerDB 快照、`--no-cross` 和硬链接去重。[README flags](https://github.com/dundee/gdu/blob/fe605ecd9ad0e0f1c7ba84131ddfa1c83c52406f/README.md#usage) 对大文件视图很有参考价值。

技术上可以捆绑 gdu helper，但这会增加 Go 二进制、Universal 架构、签名/公证、权限、版本和第二套扫描结果一致性测试。OneDisk 已经有 Swift 扫描树，不值得只为 Top N 引入它。更好的用法是：

- 用 gdu 对 OneDisk 的全盘扫描吞吐、Top N 和结果做外部 benchmark。
- 在 Swift 中实现 bounded top-K，而不是再扫描一次。
- 不使用 gdu 的删除、Shell 或文件内容查看功能。

ncdu 也是 MIT，最有价值的是其[官方 JSON 格式](https://dev.yorhel.nl/ncdu/jsonfmt)：明确区分 apparent size 与 disk size，记录 `dev`、`ino`、`nlink`、`read_error` 和 excluded reason。其旧快照自动只读设计也值得借鉴。

但 ncdu 官方手册说明 macOS firmlink 和目录硬链接不能正确处理，可能重复统计；稳定版还是 Zig/ncurses，不适合作为 OneDisk 的 APFS 主扫描器。

### GrandPerspective 与 OmniDiskSweeper：只借鉴浏览交互

GrandPerspective 是 GPL-2.0，[官方源码许可证](https://sourceforge.net/p/grandperspectiv/source/ci/master/tree/LICENSE) 不适合复制进 MIT OneDisk。它的产品设计仍值得独立实现：

- treemap 聚焦、Finder Reveal、Quick Look。
- “快速 Refresh”与完整 Rescan 分离；官方 3.0 以后 Refresh 只重扫变化目录。
- 保存/加载扫描数据后保持只读。
- 删除目录前警告：过滤掉、权限不可读或扫描后新增的内容也会随目录一起删除。
- 避免 materialize 云端占位文件。

OmniDiskSweeper 官方只承诺“按最大到最小显示，快速打开或移到废纸篓”，见[产品页](https://www.omnigroup.com/more/)。官方 [EULA](https://www.omnigroup.com/legal) 明确它是专有软件。OneDisk 只能借鉴它极简的逐级文件浏览：同级按大小倒序，主操作只保留 Open、Reveal、Trash。

## 推荐的 OneDisk 清理产品结构

### 1. 清理页只保留三个一级区块

默认页面不要展示几十条路径、说明、权限错误和保护规则。建议首屏：

1. **可安全清理**
   显示总大小和一个“安全清理”按钮，只默认选择低风险规则。
2. **建议检查**
   显示总大小和类别卡片，不默认选择；点击后才展开路径。
3. **空间线索**
   大文件、旧文件、安装包、重复文件、个人目录增长，只负责发现。

每个类别行默认只显示图标、名称、大小和一句风险说明。路径、mtime、进程阻塞、扫描错误和来源放在 DisclosureGroup 的“详细信息”里。

### 2. 通用清理规则的推荐分层

#### 默认可选：低风险、明确可再生成

- 已知应用/工具的 cache 根，且相关应用没有运行。
- `~/Library/Logs` 下超过 30 天的普通应用日志。
- 用户级 DiagnosticReports/CrashReporter 中超过 30 天的报告。
- Xcode DerivedData 超过 7 天、CoreSimulator 旧日志、已知包管理器 download cache。
- 清理前后均重新验证精确路径、身份和实际大小。

即使属于这一层，也不要把整个 `~/Library/Caches` 作为一个删除目标。应先把一级 bundle/cache 目录拆成候选；已知并验证可再生成的可默认选择，未知目录进入“建议检查”。

#### 不默认选择：需要上下文

- Chrome/Safari/Firefox cache；浏览器运行时阻塞。
- Playwright/Chrome for Testing，保留最新成对版本并确认无进程。
- Docker/OrbStack、模拟器、Android AVD、HuggingFace/Ollama 模型。
- `node_modules`、Rust `target`、Python venv、Gradle project build 等项目产物；必须展示所属项目、Git 状态/最近使用时间，不能扫到名字就删。
- App leftovers；必须先证实对应应用不存在，并限制到安全 Library 根目录。
- dmg/pkg/xip/iso 和安装型 zip；Downloads/Desktop/Mail 只发现，用户逐项确认。
- 废纸篓只显示大小和“打开废纸篓”，不并入默认一键清理。

#### 永远只发现

- 大文件、旧下载、Movies、Pictures、Photos Library、Mail/Messages 数据。
- Xcode Archives、设备备份、数据库、项目源码、应用容器文档。
- 未确认的重复文件和未知大文件。
- APFS clone 逻辑大小；不把它承诺成可回收空间。

### 3. 大文件排行应该是第一阶段功能

这项不需要引入 gdu，也不需要重新扫盘。扫描完成后遍历现有 `FileTreeStore` 一次，用 bounded min-heap 保存最大的 N 个普通文件即可。

建议默认：

- 展示 Top 100，默认门槛 500 MB，可切换 100 MB / 500 MB / 1 GB。
- “文件”和“文件夹”分开，避免目录与其子文件重复占据同一排行。
- 列：名称、allocated size、逻辑大小、mtime、类型、路径、相对上次快照增长。
- 筛选：视频、磁盘映像/安装包、压缩包、数据库、开发产物、其他；最近 7/30/90 天或一年以上。
- 操作：Quick Look、在 Finder 中显示、复制路径、移到废纸篓。
- 永远不预选删除；从旧快照打开时强制只读，删除前要求当前文件身份与大小复核。
- 对硬链接只计一次；APFS clone 只报告名义大小和证据不足，不估算真实可释放量。

“大文件”与“增长”应联动：如果某个 40 GB 文件从上次快照不存在变为出现，它在排行中应有“新增 40 GB”标记；这比单独再做一套清理扫描更能回答用户“多出来的 100 GB 从哪来”。

### 4. 重复文件放第二阶段

可以选择性适配 Mac Sai 的 BSD 纯逻辑，但 OneDisk 应采用更保守策略：

1. 文件大小分组。
2. 首尾小块 SHA-256。
3. 候选完整流式 SHA-256。
4. 用 `(device, inode)` 去掉硬链接。
5. 每组固定保留至少一份，默认不选任何副本。

不能把“相同逻辑内容”直接换算成 APFS 真实可释放量；clones 可能共享物理块。云端占位文件也不能为了 hash 被自动 materialize。

### 5. 规则模型需要比“路径列表”更丰富

建议在现有 `CleanupRule` 上逐步增加：

- `category`：通用缓存、日志、浏览器、开发、安装包、应用残留等。
- `selectionPolicy`：默认可选 / 需确认 / 只发现。
- `executor`：Trash、官方 CLI（如 `simctl`）、只报告。
- `minimumAge`、`minimumSize`、是否要求 app 未运行。
- `evidence`：当前路径大小、mtime、进程状态、所属应用/项目、快照增量。
- `source` 与规则版本：便于第三方通知和未来 macOS/Xcode 变化时审计。

扫描器只产出候选，不拥有删除能力；删除器只接收用户本次明确选择的精确候选，并在执行前重新验证。这一点不要因为追求“一键”而放松。

## 推荐实施顺序

### 第一阶段：把“简陋”问题真正解决

1. 重做清理首页为“可安全清理 / 建议检查 / 空间线索”，默认折叠详细路径。
2. 增加通用用户 cache、旧日志、诊断报告的保守规则。
3. 增加基于现有快照的“大文件排行”，与增长快照联动。
4. 增加安装包/旧下载发现，但不自动选择。
5. 为每种新规则补分类、进程阻塞、symlink、权限失败、mtime、identity revalidation 和 Trash 测试。

### 第二阶段：提高发现能力

1. 应用卸载和残留发现。
2. 项目产物发现，限制扫描根并展示 Git/最近使用证据。
3. 重复文件分阶段 hash。
4. 清理操作分组历史与可恢复撤销。

### 暂不做

- 不直接捆绑 Mole、gdu、ncdu 或另一个完整 cleaner。
- 不默认清空 Trash、Downloads、浏览器资料、容器、Archives 或项目目录。
- 不把 Universal Binary thinning、语言包删除、系统优化/“释放 RAM”混进第一版垃圾清理。
- 不提供永久删除或按住 Option 绕过 Trash。
- 不承诺目录名义大小等于 APFS 实际释放量。

## 最终推荐

OneDisk 的正确方向不是“再接一个清理器”，而是把现有安全扫描器扩展成一个统一的空间决策层：

- **Mac Sai（BSD）**提供可合法适配的分类、纯逻辑与测试基础。
- **PureMac/ClearDisk（MIT）**用于补齐路径与原生权限 UX，但只挑选小模块并重新审计。
- **gdu/ncdu（MIT）**作为性能、Top N 和快照格式的基准，不进入主运行链路。
- **Mole、Pearcleaner、DevCleaner、Cleaner for Xcode、GrandPerspective、OmniDiskSweeper**只提供产品和安全设计参考，不复制代码。

这样能同时满足三个目标：普通用户的一键清理、开发者缓存覆盖，以及“昨天多出来的 100 GB 到底在哪”的大文件/增长归因，而且不会牺牲 OneDisk 当前最重要的安全边界。
