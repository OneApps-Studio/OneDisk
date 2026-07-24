# OneDisk macOS 清理引擎候选评估

> 研究日期：2026-07-25
> 目标：为 MIT 许可的 OneDisk 寻找可复用的原生 macOS 清理能力。
> 资料范围：仅使用候选项目自己的 LICENSE、README、固定 commit 源码、测试、Release/CI 配置。
> 检查方式：固定 commit 源码审阅；其中 MacSai、Mole、PureMac 浅克隆到 `/tmp` 做只读检查，没有把任何候选代码复制进 OneDisk，也没有执行删除动作。
> 法律说明：以下是工程许可兼容性判断，不代替正式法律意见。

## 结论

**不建议把任何一个候选整体 fork 或整包塞进 OneDisk。最稳妥的方案仍是保留 OneDisk 自己的 `CleanupKit`，按模块吸收 2–3 个 permissive-license 项目的长处。**

推荐组合：

1. **MacSai：继续作为安全策略来源。** OneDisk 已经基于固定 commit `8c66f547` 适配了 `SafetyGuard`，BSD-3-Clause 与 MIT 可以共存；下一步只应继续选择性吸收可测试的纯 Swift 模块，不引入它的整个应用、数据库、菜单栏和宽泛删除引擎。
2. **MacSift：吸收“可恢复执行层”的小模块。** MIT、Swift 6、SwiftUI/SwiftPM；其 `CleaningReport`、进度模型、`NSWorkspace.recycle` 分批移到废纸篓、实际 Trash 目标验证和集成测试值得复用。但它的删除安全门只有系统路径 denylist，没有 OneDisk 所需的用户数据 allowlist、删除前身份复核和完整 TOCTOU 防护，不能原样作为最终执行器。
3. **ClearDisk：吸收清理目录元数据与增长/风险表达。** MIT、SwiftUI、菜单栏、开发缓存风险等级、硬链接估算、90 天磁盘趋势与释放结果复核都贴合 OneDisk。它没有测试 target，删除入口也缺少统一路径安全门，因此只合入目录定义、风险标签、历史模型或测量算法，不合入原删除函数。

不进入 OneDisk 核心代码：

- **Mole**：安全工程成熟，但当前是 GPL-3.0，Shell/Go CLI；只考虑调用用户自行安装并显式启用的固定版本 CLI，不能复制到 MIT 源码或静默打包进应用。
- **ncdu**：MIT、成熟、能导出 JSON，但只是通用磁盘分析器；只适合作为可选只读 CLI 扫描后端，不是 macOS 清理策略引擎。
- **PureMac**：MIT、原生 SwiftUI、覆盖面广，但 README 的“只进废纸篓”与源码中的 `removeItem`、管理员 `/bin/rm -rf` 相冲突，清理核心没有对应单元测试；现阶段只借鉴权限和分类设计。
- **Pearcleaner**：Apache-2.0 + Commons Clause，不是纯 Apache-2.0/OSI permissive license，且上游已宣布无限期暂停维护；仅可借鉴产品交互。
- **DevCleaner**：GPL-3.0，删除直接使用 `FileManager.removeItem`，范围只限 Xcode，缺少现代安全测试；仅可借鉴 Xcode 条目解释与默认选择。

## 一览表

| 候选 | 固定基线 | 许可证 | 技术栈 | 删除安全与测试 | 维护状态 | 对 OneDisk 的结论 |
|---|---|---|---|---|---|---|
| MacSai | [`8c66f547`](https://github.com/iliyami/MacSai/commit/8c66f547bb1ed6abaff15c592f5ab01b86d65d42) | BSD-3-Clause | Swift 6、SwiftUI/AppKit、SwiftPM | Trash 默认、dry-run、路径保护、批次上限、日志；测试面广，但文档数字有漂移 | 2026-07-23 提交，活跃 | **可直接合入代码：仅纯模型/安全模块** |
| MacSift | [`f0d6d756`](https://github.com/Lcharvol/MacSift/commit/f0d6d756885972976a6b665610fc23f10e11a244) | MIT | Swift 6、SwiftUI、SwiftPM | Trash、dry-run、确认、报告与集成测试；路径策略仍偏窄，CI 非阻断 | 2026-05-28 提交，较新小项目 | **可直接合入代码：Trash 执行/报告小模块，经 OneDisk 安全门重写** |
| ClearDisk | [`ec385521`](https://github.com/bysiber/cleardisk/commit/ec3855215b49b520d776db0908af35cade4ef439) | MIT | Swift 5.9、SwiftUI、SwiftPM | Trash 与释放复核；无 test target、缺少统一路径校验 | 2026-07-15 提交，活跃 | **可直接合入代码：目录元数据、风险/历史/测量；不合入删除函数** |
| PureMac | [`376b2380`](https://github.com/momenbasel/PureMac/commit/376b2380b0bffe7d614258731a58732ed65d563b) | MIT | Swift 5.9、SwiftUI、XcodeGen | allowlist、symlink 二次解析、SIP 检测；但永久删除与管理员 `rm -rf`，只有 3 个非清理测试文件 | 2026-07-19 提交，活跃 | **仅可借鉴** |
| Mole | [`6368cb58`](https://github.com/tw93/Mole/commit/6368cb583108daa3ea967f420e5a9edcb4661a2d) | GPL-3.0 | Bash + Go CLI | 分层验证、Trash、dry-run、操作日志、Bats/Go fuzz 测试，安全成熟 | 2026-07-24 提交，高活跃 | **仅可调用 CLI：用户外部安装、固定版本、默认只读/预览** |
| ncdu 2 | [`1b3d0a67`](https://g.blicky.net/ncdu.git/commit/?id=1b3d0a670e730b338de6b716e2a60cf86351e44b) | MIT | Zig + ncurses CLI | read-only 模式、删除确认、JSON/二进制导出；无 macOS 清理语义 | 2.9.2，成熟维护 | **仅可调用 CLI：只读导出/分析** |
| Pearcleaner | [`7724df71`](https://github.com/alienator88/Pearcleaner/commit/7724df7111bff82ae243301cf701992ef05ecf19) | Apache-2.0 + Commons Clause | Swift/SwiftUI | 权限/helper、卸载与残留扫描能力丰富 | README 明确 On Hold | **仅可借鉴** |
| DevCleaner | [`8039d1bc`](https://github.com/vashpan/xcode-dev-cleaner/commit/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2) | GPL-3.0 | Swift/AppKit、Xcode project | dry-run、Xcode 运行检测；永久 `removeItem`，未发现测试 target | 2026-05-18 有提交，但核心设计偏旧 | **仅可借鉴** |

“可直接合入代码”只表示许可证允许且指定模块有复用价值；不表示可以未经安全审阅、归属标注和 OneDisk 测试就复制。

## 1. MacSai

### 许可与技术栈

- BSD 3-Clause 允许修改和二进制/源码再分发，但必须保留版权、许可与免责声明，且不能用原作者名义背书。
- Swift 6、macOS 14+；SwiftPM 将 `MacCleanKit` 独立为 library，应用和菜单栏是另外的 executable target。
- GRDB 只由主应用 target 使用，`MacCleanKit` 本身无外部依赖，适合挑选纯模型。

来源：

- [BSD-3-Clause LICENSE](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/LICENSE#L1-L28)
- [Package.swift 的平台、产品和 target 边界](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Package.swift#L1-L53)

### 功能与安全模型

`SafetyGuard` 做了空路径/NULL、SIP/受保护路径、macOS `/var`/`/private/var` 等 firmlink 规范化、symlink 目标变化和批次上限校验；`CleaningEngine` 支持 Trash、永久删除和 dry-run，分块处理大批量任务，记录操作日志。

重要边界：

- `SafetyGuard` 只挡系统级危险路径；它明确允许 `~/Documents` 等普通用户文件，因此必须与 OneDisk 的“候选目录 allowlist + 个人数据 denylist”共同使用。
- `CleaningEngine` 每项删除前重新执行路径验证，但没有保存扫描时的 inode/device 并在删除瞬间做身份比对；OneDisk 不应直接换成这套完整引擎。
- 它提供 `.permanent` 模式，而 OneDisk 当前承诺显式用户动作且只走 macOS Trash，不能开放该模式。

来源：

- [`SafetyGuard` 的校验流程](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Sources/MacCleanKit/SafetyGuard.swift#L38-L153)
- [受保护路径与批次上限](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Sources/MacCleanKit/Constants.swift#L25-L63)
- [`CleaningEngine` 的 Trash/permanent/dry-run 和逐项复核](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Sources/MacClean/Core/Cleaner/CleaningEngine.swift#L132-L235)

### 测试与维护状态

固定 checkout 静态统计有 85 个 `*Tests.swift` 文件、643 个 `func test...` 方法；安全测试覆盖系统路径、firmlink、symlink、批次限制和 orphan 范围。不过同一 commit 的 README 标注 “486 passing”，`docs/TESTING.md` 开头仍写 “Today: 65 tests”，说明测试文档没有同步，不能只信 badge。此轮按要求只读检查，没有重新运行测试。

来源：

- [SafetyGuard 对抗测试](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/Tests/MacCleanKitTests/SafetyGuardTests.swift#L11-L319)
- [README 的测试说明](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/README.md#L275-L310)
- [仍未同步的测试路线图开头](https://github.com/iliyami/MacSai/blob/8c66f547bb1ed6abaff15c592f5ab01b86d65d42/docs/TESTING.md#L1-L10)

### 可复用边界

**可直接合入代码：**

- `SafetyGuard`：OneDisk 已经适配，继续保留 BSD notice；
- `CleanSummary`、操作日志模型、测试 fixture 等纯 Foundation 模块，可逐个审阅；
- `AppCacheOwnership`/`CleanFilter` 的纯判断逻辑，可作为扩展目录分类的候选。

**不直接合入：**

- 整个 `CleaningEngine`；
- `.permanent` 删除模式；
- GRDB、FSEvents、XPC helper、菜单栏和主 UI；
- 涉及 malware、shredder、universal binary thinning 等偏离 OneDisk 核心目标的模块。

## 2. MacSift

### 许可与技术栈

- MIT，可在保留版权和许可文本的前提下修改、合并和发布。
- Swift 6、SwiftPM、macOS 15+；单 executable target 和一个 test target，结构清楚。
- 功能包括缓存/日志/大文件/Xcode/开发缓存/旧下载/Mail 附件扫描、按应用聚合、检查器操作和 Trash 删除。

来源：

- [MIT LICENSE](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/LICENSE#L1-L21)
- [Package.swift](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/Package.swift#L1-L30)
- [功能与架构](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/README.md#L92-L152)

### 安全模型

优点：

- 第一次启动默认 dry-run；
- 删除前有预览/确认，超过 10 GB 额外警告；
- 普通文件通过 `NSWorkspace.recycle` 每 500 个一批移到废纸篓，失败后逐项重试并输出可审计报告；
- 报告保留首个实际 Trash 目标，测试验证文件确实出现在用户废纸篓，而不只是原路径消失。

不足：

- 引擎的硬保护主要是 `/System`、`/usr`、`/bin`、`/sbin` 和卷根元数据名称；
- `normalize` 是字符串/URL standardize，没有在删除前把原路径和解析后的 symlink 目标绑定比较；
- 未见“扫描时 device/inode → 删除前再次校验”的身份策略；
- 扫描可覆盖整个 home，最终安全性较依赖上游分类器和 UI 选择。

因此，其 Trash 批处理与报告值得复用，路径准入必须完全由 OneDisk 的 `CleanupCatalog`、`TrashSafetyPolicy`、`CleanupSafetyGuard` 和未来的 inode/device 复核控制。

来源：

- [README 的安全承诺](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/README.md#L24-L35)
- [系统路径保护与批次定义](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/MacSift/Services/CleaningEngine.swift#L37-L114)
- [批量 recycle、失败逐项处理和报告](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/MacSift/Services/CleaningEngine.swift#L193-L316)
- [Trash 目标的集成测试](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/MacSiftTests/CleaningEngineIntegrationTests.swift#L67-L97)

### 测试与维护状态

上游 README 声称 100 个测试；固定 commit 包含 29 个测试源文件，覆盖清理集成、安全路径、扫描、分组、Trash、Time Machine 和卸载。CI 仍有明显缺口：workflow 只在 PR/手动触发，使用 `continue-on-error: true`，注释明确说本机测试才是 source of truth。因此这是有测试意识的较新项目，但不能把绿色 CI 当强保证。

来源：

- [README 的测试命令和声明](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/README.md#L158-L169)
- [CI 的非阻断配置](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/.github/workflows/test.yml#L1-L32)
- [安全测试](https://github.com/Lcharvol/MacSift/blob/f0d6d756885972976a6b665610fc23f10e11a244/MacSiftTests/SecurityTests.swift)

### 可复用边界

**可直接合入代码，经重构后使用：**

- `CleaningReport` / `CleaningProgress` 数据结构；
- `NSWorkspace.recycle` 分批 Trash 的执行策略；
- 成功目标、失败项、实际释放量的报告方式；
- 清理预览和大额二次确认的交互思路及对应测试。

**不直接合入：**

- 原 `isProtectedPath` 作为唯一安全门；
- 整个扫描器、更新器和 Tahoe UI；
- Time Machine 删除与自卸载逻辑。

## 3. ClearDisk

### 许可、技术栈与功能

- MIT；Swift 5.9、SwiftUI、SwiftPM、macOS 14+，无第三方 package。
- 菜单栏监控 63 类开发缓存，给出 Safe/Caution/Risky 风险、解释、Xcode 运行检测、项目构建产物扫描、清理历史和 90 天磁盘趋势/线性增长预测。
- 源码只有一个 executable target、3 个主 Swift 文件；`Package.swift` 没有 test target，固定 commit 归档也没有测试目录。

来源：

- [MIT LICENSE](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/LICENSE#L1-L21)
- [Package.swift](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/Package.swift#L1-L13)
- [功能列表](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/README.md#L35-L53)
- [开发缓存目录示例](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/README.md#L114-L151)

### 安全模型

优点：

- 普通清理使用 `FileManager.trashItem`，失败不降级为永久删除；
- 清理后检查原路径是否仍存在，并重新测量剩余目录，避免“显示释放但实际未释放”；
- safe clean 排除 Risky 项；
- 分配大小估算考虑 sparse file 和 hard link 的 link count。

风险：

- `moveToTrash(path:)` 接受字符串路径后直接执行，没有统一 allowlist、系统/个人数据 denylist、symlink 解析比对或删除前身份复核；
- 项目构建产物是动态发现路径，也会直接进入相同入口；
- `emptyTrash` 使用永久 `removeItem`，与 OneDisk 的保护策略不一致；
- 目录风险等级是硬编码字符串，缺少测试防止“路径新增但等级错误”。

来源：

- [释放量复核与 Trash-only 普通清理](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/Sources/ClearDisk/DiskMonitor.swift#L742-L841)
- [永久清空废纸篓](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/Sources/ClearDisk/DiskMonitor.swift#L843-L865)
- [硬链接和 allocated size 估算](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/Sources/ClearDisk/DiskMonitor.swift#L1152-L1176)

### 增长历史的价值

ClearDisk 每小时最多记录一个 `usedBytes`，保留 90 天，并基于首尾点估算日增长率和剩余天数。这对 OneDisk 的顶部概览有参考价值，但它只有整盘用量历史，不能回答“具体哪个路径增长”。OneDisk 应复用其轻量历史模型/展示方式，同时继续保存自己的目录快照树，用相邻快照做路径 delta。

来源：

- [磁盘快照、90 天保留和预测](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/Sources/ClearDisk/DiskMonitor.swift#L198-L272)
- [趋势图与增长率 UI](https://github.com/bysiber/cleardisk/blob/ec3855215b49b520d776db0908af35cade4ef439/Sources/ClearDisk/MainView.swift#L802-L900)

### 可复用边界

**可直接合入代码，经模型化和测试后使用：**

- 缓存类别、风险、解释、关联进程的元数据；
- hard-link-aware allocated-size 估算；
- 小型 `UsageSnapshot`、90 天保留、趋势图交互；
- 清理后重新扫描、失败不计释放量的结果原则。

**不直接合入：**

- `moveToTrash`、`cleanCaches`、`emptyTrash`；
- 动态项目目录发现后直接删除；
- 无测试的字符串风险等级。

## 4. PureMac

### 许可、技术栈与功能

- MIT；Swift 5.9、SwiftUI、macOS 13+，使用 Sparkle 和 XcodeGen。
- 功能包括卸载、orphan、系统/用户/开发/包管理/Docker 清理、菜单栏、计划任务和 Full Disk Access 引导。
- 固定 checkout 只有 3 个测试文件、4 个 `test...` 方法，内容集中在语言、AppState 和本地化，没有清理/路径安全测试。

来源：

- [MIT LICENSE](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/LICENSE#L1-L21)
- [project.yml 的 Swift、平台、依赖和 test target](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/project.yml#L1-L71)
- [测试目录](https://github.com/momenbasel/PureMac/tree/376b2380b0bffe7d614258731a58732ed65d563b/PureMacTests)

### 安全模型与关键矛盾

源码有可取之处：删除前解析 symlink、要求 allowlist、再次解析以缩小 TOCTOU 窗口、检测 SIP/immutable/xattr，并给 orphan 使用更保守的 volatile-data allowlist。

但不能采用清理引擎：

- README 明确宣称 “Trash, never `rm`” 和没有自动删除；
- 普通清理实际调用 `FileManager.removeItem`；
- 权限失败后的管理员分支用 AppleScript 执行 `/usr/bin/xargs -0 /bin/rm -rf`；
- allowlist 包含整个 `~/Library/Containers`、`Application Support`、`Preferences`、`Archives` 等高风险根，虽由 scanner 分类约束，仍不符合 OneDisk 的保护承诺；
- 计划清理会由 LaunchAgent 调用 `--scheduled-clean`，也不符合 OneDisk “后台只扫描、不清理”的原则。

来源：

- [README 的 Trash-only 承诺](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/README.md#L87-L98)
- [普通清理的 symlink 校验和 `removeItem`](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Services/CleaningEngine.swift#L94-L166)
- [管理员 `/bin/rm -rf` 分支](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Services/CleaningEngine.swift#L175-L296)
- [宽范围删除 allowlist](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Services/CleaningEngine.swift#L429-L490)
- [SIP/immutable 检测](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Logic/Utilities/FileProtection.swift#L1-L42)
- [orphan 保守 allowlist](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Logic/Utilities/OrphanSafetyPolicy.swift#L1-L75)
- [LaunchAgent 计划任务](https://github.com/momenbasel/PureMac/blob/376b2380b0bffe7d614258731a58732ed65d563b/PureMac/Services/SchedulerService.swift#L97-L148)

### 结论

**仅可借鉴。** 许可证允许摘取代码，但在补齐清理安全测试、缩窄 allowlist 和统一 Trash-only 之前，工程风险高于复用收益。可参考其 FDA 重试 UI、SIP 标记和 orphan policy，不采用 `CleaningEngine`。

## 5. Mole

### 许可与技术栈

- 当前 LICENSE 是 GPL-3.0，不是 MIT；把其 Shell/Go 代码复制进 OneDisk 或与 OneDisk 组成同一衍生程序会产生 GPL 义务。
- 主体是 Bash，磁盘分析/状态等部分是 Go 二进制；不是 Swift library。
- 提供 `clean`、`analyze`、`uninstall`、`purge`、`status`、`history`，其中 analyze/status 支持 JSON。

来源：

- [GPL-3.0 LICENSE](https://github.com/tw93/Mole/blob/6368cb583108daa3ea967f420e5a9edcb4661a2d/LICENSE#L1-L45)
- [安全预览与日志命令](https://github.com/tw93/Mole/blob/6368cb583108daa3ea967f420e5a9edcb4661a2d/README.md#L69-L99)
- [analyze/status JSON](https://github.com/tw93/Mole/blob/6368cb583108daa3ea967f420e5a9edcb4661a2d/README.md#L229-L266)

### 安全与成熟度

Mole 是本轮安全工程最完整的 CLI：

- 所有删除进入统一 validator/wrapper；
- 拒绝空、相对、遍历、控制字符、关键系统根和 symlink/ancestor redirect；
- 对系统 app、敏感第三方 app、浏览器记录、Codex session、OrbStack 数据等有专门保护；
- `mo analyze` 的临时删除走 Finder Trash，支持 dry-run、测试模式和操作日志；
- 固定 checkout 有 54 个 Bats 文件和 23 个 Go `_test.go` 文件，包含危险路径 corpus 与 fuzz 测试。

来源：

- [分层安全模型](https://github.com/tw93/Mole/blob/6368cb583108daa3ea967f420e5a9edcb4661a2d/docs/SECURITY_DESIGN.md#L38-L226)
- [危险路径 Bats 测试](https://github.com/tw93/Mole/blob/6368cb583108daa3ea967f420e5a9edcb4661a2d/tests/path_validation_fuzz.bats#L1-L132)
- [保护 Codex 与其他敏感数据的源码](https://github.com/tw93/Mole/blob/6368cb583108daa3ea967f420e5a9edcb4661a2d/lib/core/app_protection.sh#L332-L360)

### 结论

**仅可调用 CLI，不可合入 OneDisk 源码。**

如果未来加入可选 Mole adapter，必须同时满足：

1. 仅连接用户自行安装的 Mole，不随 OneDisk bundle；
2. 校验支持的固定版本和 JSON schema，版本不匹配则拒绝；
3. 默认只运行 `analyze --json`、`status --json` 或 destructive 命令的 `--dry-run`；
4. 真正清理仍回到 OneDisk 自己的候选复核和 Trash 执行器；
5. UI 明示外部工具、命令、版本和输出，不在后台静默执行。

由于 OneDisk 已有原生扫描和快照，Mole CLI adapter 不是第一阶段必需项。

## 6. ncdu / du 类

### 许可、技术栈与能力

- 官方 ncdu 2 `zig` 分支为 MIT，固定基线是 2.9.2；Zig + ncurses，面向 POSIX 终端。
- 可把目录树导出为 JSON 或压缩二进制，extended 模式包含 owner、permission、mtime。
- 从导出文件导入时默认禁用删除、刷新和 shell；`-r`/`-rr` 可关闭删除和 shell。
- 现场扫描默认允许内置删除，并用确认降低误操作；也可以用自定义命令改成 Trash。

来源：

- [官方固定 commit](https://g.blicky.net/ncdu.git/commit/?id=1b3d0a670e730b338de6b716e2a60cf86351e44b)
- [官方 MIT LICENSE](https://g.blicky.net/ncdu.git/tree/LICENSES/MIT.txt?id=1b3d0a670e730b338de6b716e2a60cf86351e44b)
- [官方 README](https://g.blicky.net/ncdu.git/tree/README.md?id=1b3d0a670e730b338de6b716e2a60cf86351e44b)
- [JSON/二进制导出与 extended metadata](https://g.blicky.net/ncdu.git/tree/ncdu.1?id=1b3d0a670e730b338de6b716e2a60cf86351e44b)

### 结论

**仅可调用 CLI，而且只建议只读调用。** ncdu 能解决“大目录扫描/导出”，不能判断 Xcode Archives、浏览器 profile、CoreSimulator、Codex session、APFS clone 等 macOS 专用风险，也不提供 OneDisk 的增长归因模型。它的 JSON 输出可作为低优先级备用扫描后端；正常 OneDisk 安装不应依赖用户另装 Zig/ncurses 工具。

通用 `du`/`gdu` 同样只能提供当前尺寸，不提供安全删除策略、路径历史、Trash receipt 或恢复模型，因此不作为清理引擎基础。

## 7. Pearcleaner

### 许可、技术栈与功能

- 许可证是 Apache-2.0 **附加 Commons Clause**，明确不给 “Sell the Software” 权利，并要求保留附加条件；不能当作普通 Apache-2.0 permissive 项目。
- Swift/SwiftUI，macOS 13+；有 app uninstall、orphan、Finder Extension、PKG/plugin/service/Homebrew 管理、Sentinel 监控和 privileged helper。
- README 明确说明自 2025 年底基本停止开发，issue、PR、feature 和 release 无限期 on hold。

来源：

- [Commons Clause + Apache-2.0 LICENSE](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/LICENSE.md#L1-L24)
- [On Hold 状态](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/README.md#L1-L25)
- [功能与权限](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/README.md#L44-L94)
- [上游自己的许可说明](https://github.com/alienator88/Pearcleaner/blob/7724df7111bff82ae243301cf701992ef05ecf19/README.md#L118-L122)

### 结论

**仅可借鉴。** 不复制源码、不打包二进制。可参考 app uninstall 的 related-file 展示、Finder 入口、残留分组和权限说明；OneDisk 需要独立实现。

## 8. DevCleaner

### 许可、技术栈与功能

- GPL-3.0；Swift/AppKit Xcode project。
- 只处理 Device Support、Archives、DerivedData、文档缓存、旧设备日志和旧文档下载。
- 支持 dry-run、检测 Xcode 是否运行、security-scoped bookmark。
- 上游自己提示依赖未公开 Xcode 目录结构，可能随 Xcode 版本失效。

来源：

- [GPL-3.0 LICENSE](https://github.com/vashpan/xcode-dev-cleaner/blob/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2/LICENSE#L1-L45)
- [功能、风险提示与许可说明](https://github.com/vashpan/xcode-dev-cleaner/blob/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2/README.md#L5-L73)
- [Xcode 运行检测与目录结构检查](https://github.com/vashpan/xcode-dev-cleaner/blob/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2/DevCleaner/Model/XcodeFiles.swift#L79-L155)

### 安全与结论

实际删除是对扫描得到的 URL 直接调用 `FileManager.removeItem`；没有 Trash、路径二次解析、inode/device 复核或统一安全门。固定 commit 没有发现测试 target。Archives 等不可再生成内容虽默认不自动全选，但不符合 OneDisk 的永久保护要求。

- [删除循环与 `removeItem`](https://github.com/vashpan/xcode-dev-cleaner/blob/8039d1bca189ab426f09ae97c9aaade1a1d1a6b2/DevCleaner/Model/XcodeFiles.swift#L765-L825)

**仅可借鉴。** 可参考 Xcode 缓存条目的解释、项目名解析和“保留最新版本”默认选择；不复制 GPL 代码，不采用删除实现。

## 推荐的 OneDisk 清理架构

OneDisk 当前已经有：

- `CleanupCatalog` / `CleanupAdvisor` / `CleanupAnalysisService`
- `CleanupSafetyGuard`（MacSai BSD-3-Clause 适配）
- 更严格的个人数据、代码、Archives、模拟器、Codex、Trash 保护规则
- 扫描快照、磁盘增长历史和 macOS Trash 操作

因此，不再引入第二套“全能 CleanerManager”。建议把能力拆成以下单向管线：

```text
OneDisk snapshot/delta
  → CleanupCatalog（声明式目录、风险、年龄、运行进程）
  → CleanupPlan（Safe / Review / Protected）
  → 精简确认页（默认只选 Safe）
  → CleanupExecutor
       1. allowlist + protected-data policy
       2. symlink/firmlink 解析
       3. 扫描 identity 与删除前 device/inode 复核
       4. 运行进程检查
       5. NSWorkspace.recycle 分批移入 Trash
       6. 原路径/Trash 目标/目录大小/df 复核
  → CleanupReceipt（成功、失败、实际空间变化、可恢复位置）
```

来源分工：

| OneDisk 模块 | 上游参考 | 采用方式 |
|---|---|---|
| `CleanupSafetyGuard` | MacSai | 已适配；补充用户数据 allowlist、identity 与 mount 检查 |
| `CleanupExecutor` | MacSift | 采用分批 recycle、进度和结果模型；安全门由 OneDisk 实现 |
| `CleanupCatalog` | ClearDisk + Mole 文档 | 仅采用 permissive 元数据/独立重写规则；不复制 Mole GPL 代码 |
| 大小测量 | ClearDisk | 采用 allocated-size + hard-link 意识，增加 APFS clone 特殊标记 |
| 增长概览 | ClearDisk + OneDisk snapshot | 复用轻量趋势交互；路径增长必须来自 OneDisk 结构化 delta |
| 可选高级扫描 | ncdu | 后期只读 CLI adapter；第一阶段不依赖 |

## 合入前必须补齐的安全测试

不论采用哪一个候选的片段，OneDisk 的单一删除入口至少要有：

1. `/System`、`/usr`、`/bin`、`/sbin`、`/Library/Apple`、`/private/var/db` 拒绝测试；
2. `Desktop`、`Documents`、`Downloads`、Mail、Messages、Photos、Keychains、CloudStorage、Chrome profile、Codex session、代码 worktree、Xcode Archives、CoreSimulator Devices 拒绝测试；
3. leaf symlink、ancestor symlink、`..`、双斜线、控制字符、firmlink 别名测试；
4. 扫描后把目标替换为 symlink/不同 inode/不同 volume 的 TOCTOU 测试；
5. active Xcode/Chrome/Playwright/Docker/包管理进程保护测试；
6. dry-run 绝不写盘、Trash 失败绝不降级永久删除；
7. 每批部分失败、取消、权限拒绝和应用重启后的 receipt 恢复；
8. Trash 目标存在、原路径消失、相关目录重扫和 `df` 差异分开报告；
9. hard link、sparse file、APFS clone 不夸大可释放空间；
10. 所有清理类别的多语言标题、风险、原因和错误信息覆盖测试。

## 最终建议

按价值/风险排序：

1. **立刻做：** 保持 OneDisk `CleanupKit`，不再换底座；把 MacSai 的现有归属和 BSD notice 保持完整。
2. **第一批合入：** 从 MacSift 采用/改写 Trash 批处理、进度和 receipt；从 ClearDisk 采用目录元数据、风险解释、hard-link 估算与轻量趋势模型。每个上游片段单独记录固定 commit、原文件、变更说明和许可证。
3. **第二批合入：** 扩展 OneDisk `CleanupCatalog`，只增加确定可再生成且可以测试的目录；Archives、Downloads、容器、浏览器 profile、模拟器设备、Codex、worktree 继续保持 Protected。
4. **暂不做：** Mole/ncdu 外部 CLI 适配。原生扫描与快照已能支撑第一阶段，“一键清理”的核心瓶颈是候选策略和统一安全执行器，不是再加一个扫描器。
5. **明确排除：** SparkClean、Pearcleaner、Mole、DevCleaner 的源码整合；PureMac 的 `CleaningEngine`；任何管理员 `rm -rf`、后台自动清理、自动清空废纸篓。
