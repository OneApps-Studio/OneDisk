# SparkClean → OneDisk 整合研究

> 研究日期：2026-07-25
> 上游仓库：[georgekhananaev/spark-clean](https://github.com/georgekhananaev/spark-clean)
> 审阅基线：[`bf73ef16cd8ecb93ca07252b4ef1cc6498443019`](https://github.com/georgekhananaev/spark-clean/commit/bf73ef16cd8ecb93ca07252b4ef1cc6498443019)（`v1.4.0`）
> 资料范围：仅使用上游 GitHub 仓库的 README、LICENSE、源码、测试、Release 和 GitHub Actions。

## 结论

**不建议、也不应在 OneDisk 当前的 MIT 许可下直接复制或合并 SparkClean 源码。**

SparkClean 不是 MIT：它使用作者自定义的 “Non-Commercial Open Source License”。该许可证只允许个人、教育和非商业用途；允许非商业 fork/再分发的前提是完整保留原许可证；同时限制应用商店/分发平台发布、商业用途、再品牌化和白标。OneDisk 当前以 MIT 授权并使用 OneDisk 品牌，未来也不应被非商业条款锁死。因此，**免费发布并不足以解决兼容性问题**；除非作者针对 OneDisk 提供明确的书面授权或将指定代码双重许可为 MIT，否则不能把 SparkClean 代码并入 OneDisk。

可行的方案是：

1. 把 SparkClean 当作功能与安全设计参考，不复制源码；
2. 基于 OneDisk 已有的 `CleanupKit`、扫描快照、废纸篓确认流程和增长历史，独立实现清理能力；
3. 若确实希望复用其实现，先取得覆盖指定版本、指定文件、再品牌化、GitHub/DMG/App Store 分发以及未来商业用途的 MIT 或等价书面授权。

以上是工程许可风险判断，不代替正式法律意见。

## 1. 许可证是否允许整合

### 1.1 许可证实际条款

SparkClean 的许可证：

- 将收费、付费服务、商业软件整合、广告或其他变现、再品牌化/白标、企业生产力使用等都定义为 “Commercial Use”；
- 只授权个人、教育、学术和非商业使用；
- 允许非商业 fork/修改/再分发，但必须完整保留该许可证；
- 明确禁止未经书面同意上传到 App Store 或其他分发平台；
- 明确禁止以任何名称或账号提交软件或衍生品到应用商店/分发平台；
- 贡献者提交贡献时还需向作者转让全部权利。

直接来源：

- [LICENSE：商业用途定义](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/LICENSE#L15-L37)
- [LICENSE：许可授予与保留原许可证要求](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/LICENSE#L39-L50)
- [LICENSE：再品牌化、应用商店和衍生作品限制](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/LICENSE#L52-L67)
- [LICENSE：贡献权利转让](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/LICENSE#L77-L82)

### 1.2 对 OneDisk 的含义

| 方案 | 是否建议 | 原因 |
|---|---:|---|
| 复制 SparkClean 文件并继续把 OneDisk 整体标为 MIT | **不可行** | 上游代码必须保留其非商业许可证，不能被重新许可为纯 MIT。 |
| 保持 OneDisk 免费，在 GitHub 发布 SparkClean 衍生代码 | **高风险，不建议** | 仍涉及再品牌化、完整许可证保留、非商业用途边界；未来商业化和部分分发方式会被阻断。 |
| 把 SparkClean 作为独立二进制随 OneDisk 分发 | **不可行/高风险** | “bundling”、分发平台和衍生分发均受限制。 |
| 仅研究产品行为，独立编写 OneDisk 实现 | **推荐** | 不把上游受限代码或素材复制进 OneDisk。 |
| 获得作者对指定代码的 MIT 双重许可或书面豁免 | **可进一步评估** | 必须覆盖再品牌、分发、未来商业用途及衍生代码许可。 |

## 2. 技术栈与工程成熟度

SparkClean 是原生 macOS 应用：

- SwiftUI 主界面，必要处使用 AppKit；
- macOS 14+；
- 无 CocoaPods 和 Swift Package 依赖；
- 当前 CI 明确使用 Xcode 26 / Swift 6.2，并启用 Main Actor 默认隔离与 approachable concurrency；
- Release 使用 Hardened Runtime；管理员操作依赖 Apple Events entitlement；
- Release 构建和单元测试由 GitHub Actions 执行，但签名、公证、DMG、Homebrew cask 和 Sparkle 更新仍主要是手工说明。

直接来源：

- [README：平台、SwiftUI、无第三方依赖](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/README.md#L1-L17)
- [README：构建要求与方式](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/README.md#L99-L118)
- [Build workflow：Xcode 26 / Swift 6.2 与 Release 构建](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/.github/workflows/build.yml#L9-L30)
- [Tests workflow：CI 只运行 `SparkCleanTests`](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/.github/workflows/tests.yml#L9-L32)
- [Release 文档：签名、公证和更新仍需手工处理](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/docs/RELEASE.md#L1-L70)
- [Apple Events entitlement](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/SparkClean.entitlements#L1-L8)

### 工程风险提示

- `CleanupManager.swift` 约 4,800 行，同时承载扫描定义、异步扫描、选择状态、磁盘统计、命令执行、删除协调和报告，难以作为独立库嵌入。
- 核心数据模型直接依赖 `SwiftUI.Color`，扫描管理器同时依赖 SwiftUI/AppKit/Foundation/Darwin；边界不适合直接加入 OneDiskCore。
- 上游有大量删除策略/恢复测试，但 GitHub Actions 没有运行 UI 测试目标；仓库中的 UI 测试主要覆盖启动与 Scan 按钮。
- String Catalog 当前只有空的英语源目录，不能满足 OneDisk 的英、德、西、法、意、简中要求。

直接来源：

- [CleanupManager 的 UI 状态与服务职责耦合](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L8-L70)
- [模型直接依赖 SwiftUI](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/Models/Models.swift#L8-L108)
- [安全与删除单元测试](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkCleanTests/SparkCleanTests.swift#L1272-L1744)
- [UI 测试当前覆盖](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkCleanUITests/SparkCleanUITests.swift#L1-L50)
- [空的 String Catalog](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/Localizable.xcstrings)

## 3. 现有清理分类

SparkClean 的一级分类是：

1. System
2. Storage
3. Browsers
4. Developer Tools
5. Package Managers
6. Large Files
7. Privacy
8. Docker
9. Applications

每个候选使用 Safe、Review、Caution 三级风险；代码注释规定只有 Safe 默认选中。模型还记录类别允许删除的根目录、排除路径、关联应用、是否只能删除子项、是否必须永久删除、是否支持逐项选择，以及 Docker/Ollama 专用清理命令。

直接来源：

- [分类与风险级别](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/Models/Models.swift#L13-L108)
- [CleanupCategory 的安全与执行字段](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/Models/Models.swift#L160-L236)
- [扫描定义的默认选择原则](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L295-L306)

主要覆盖面：

- 系统：日志、崩溃报告、Saved State、软件更新缓存、废纸篓、Quick Look、字体和语音缓存；
- 浏览器与隐私：Safari/Chrome/Firefox/Arc/Edge/Brave 缓存，以及历史、Cookie、Recent Items、Shell History；
- 开发工具：Xcode DerivedData/Cache/Device Support/Archives/Previews、Android/Gradle、Playwright/Cypress/Puppeteer、编译器缓存、Bazel、AI 模型缓存、虚拟机数据；
- 包管理器：Homebrew、CocoaPods、SwiftPM、npm/Yarn/pnpm/Bun、pip、Conda、Bundler、Go、Cargo、Maven、Composer、NuGet/Dart、uv；
- 应用缓存：VS Code/Cursor、JetBrains、Adobe、Slack、Discord、Teams、Zoom、Telegram、Office、WhatsApp、WeChat、OneDrive、Dropbox、Steam、Podcasts、Music；
- 智能扫描：旧下载、旧截图、安装包、大文件、未使用应用、`node_modules`、Next.js `.next`、Rust `target`、虚拟环境、iOS 备份、消息附件、应用残留、断链；
- CLI 资源：Docker dangling images/stopped containers/build cache 和逐个 Ollama 模型。

直接来源：

- [系统、浏览器、隐私、Xcode 和包管理器定义](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L307-L654)
- [应用与更多开发缓存定义](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L655-L968)
- [第二阶段智能扫描列表](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L1019-L1090)
- [README 的用户可见能力总览](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/README.md#L45-L79)

## 4. 扫描机制

扫描分两阶段：

1. **声明式固定路径扫描**：先解析所有扫描定义，检测父子路径重叠；对子扫描项做排除，避免双计；只有真正测量并显示过的路径才能成为删除 allowlist。
2. **智能 walker/CLI 扫描**：发现旧文件、项目构建产物、Docker/Ollama、应用残留、大文件等动态目标；输出结果再次经过统一删除策略过滤。

其他行为：

- 支持全量扫描和单个分类重扫；
- 单分类扫描被取消时会恢复此前的完整结果；
- 扫描支持取消，内存压力达到 critical 时自动取消；
- 目录测量使用 allocated size，并对可能共享内容的 APFS clone 做去重估算；
- 跳过 symlink、iCloud/File Provider 条目和挂载卷；
- 扫描后把最新结果原子写入 `~/Library/Logs/SparkClean/latest-scan.json`，覆盖旧文件而不是无限累积。

直接来源：

- [扫描主流程与两阶段设计](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L990-L1247)
- [取消、部分结果恢复与最终排序](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L1249-L1320)
- [最新扫描审计快照](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L1322-L1400)
- [智能扫描结果再次经过删除策略](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L1402-L1448)
- [README：本地审计文件与清理例外](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/README.md#L81-L97)

## 5. 删除机制与安全保护

### 5.1 默认删除行为

- 文件默认使用 `FileManager.trashItem` 移到废纸篓；
- 废纸篓失败不会静默降级为永久删除，而是进入管理员授权分支或报告失败；
- Docker 使用自己的 CLI prune 命令；
- Ollama 使用 `ollama rm`；
- 废纸篓内项目必须永久删除；
- 用户若在设置中主动关闭 “prefer Trash”，Safe/Review 可永久删除，但 Caution 仍强制移到废纸篓；
- 清理后使用实际成功结果更新状态，不把失败路径伪装成已释放空间。

直接来源：

- [README：默认移到废纸篓与 CLI 例外](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/README.md#L81-L89)
- [清理流程：运行应用保护与 Docker/Ollama 分支](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L1429-L1618)
- [文件清理、allowlist、废纸篓模式和残留复核](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManager.swift#L1620-L1915)

### 5.2 统一安全门

`DeletionPolicy` 与 `FileRemover` 是最有参考价值的部分。它们实现：

- 系统路径、Home、Desktop/Documents/Downloads、Mail/Messages/Keychains/Accounts、SSH/GPG、CloudStorage/Mobile Documents 等保护；
- 组件边界 allowlist，空 allowlist 一律拒绝；
- symlink escape、防 `/private` 别名绕过；
- 禁止应用包内部、framework、Photos/Music/Final Cut/Logic/GarageBand/sparsebundle 等文档包；
- Time Machine 路径硬拒绝；
- 删除时再次检查类型、device + inode 身份，防止扫描后路径被替换；
- 只允许启动盘/Home 所在设备，拒绝外置盘和嵌套挂载；
- 拒绝 iCloud/File Provider 项和 volume；
- 浏览器隐私数据库或应用缓存对应的应用仍在运行时跳过；
- root-owned 项目需要用户先看精确路径清单，再通过 AppleScript 请求管理员权限，操作后逐项验证。

直接来源：

- [DeletionPolicy：保护路径与分类专用 profile](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/DeletionPolicy.swift#L18-L109)
- [DeletionPolicy：路径深度、allowlist、symlink 与扩展保护](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/DeletionPolicy.swift#L110-L257)
- [FileRemover：删除时身份、设备、iCloud 和 volume 复核](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/FileRemover.swift#L101-L177)
- [FileRemover：管理员授权、二次复核和结果验证](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/FileRemover.swift#L179-L329)

### 5.3 恢复与审计

- 每次成功移到废纸篓都会立刻写入 session manifest；
- 默认保留最近 10 个 manifest；
- Restore 不覆盖原路径已有文件；
- Restore 会验证 manifest 路径、废纸篓边界、device/inode 和目标设备，防止用户可写 manifest 被篡改成任意文件移动；
- 删除日志默认保留 90 天、最多 200 个文件，目录和日志权限分别设为 `0700`/`0600`。

直接来源：

- [CleanupManifest：持久化、保留和 Restore](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManifest.swift#L1-L215)
- [CleanupSessionRecorder：每项写入与完成标记](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/CleanupManifest.swift#L217-L323)
- [DeletionAuditLogger：有界审计日志](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/DeletionAuditLogger.swift#L1-L188)

## 6. 权限模型

SparkClean 不是沙盒应用；entitlements 中只有 Apple Events 自动化权限。完整扫描依赖用户在系统设置中手动授予 Full Disk Access。Desktop、Documents、Downloads 和管理员操作分别有用途说明。普通无法访问的类别应返回缺失/部分结果，不能假设为 0。

管理员路径通过 `NSAppleScript` 的 `do shell script ... with administrator privileges` 获得临时授权，并不是常驻 privileged helper。随机临时目录和脚本使用 `0700`，但这仍会给 OneDisk 带来新的 Apple Events entitlement、签名、公证、用途说明和授权交互成本。

直接来源：

- [Full Disk Access 的产品说明](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/README.md#L91-L97)
- [entitlements 只有 Apple Events](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/SparkClean.entitlements#L1-L8)
- [Info.plist 权限用途说明](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/Info.plist#L23-L35)
- [管理员操作实现](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/FileRemover.swift#L179-L329)

## 7. UI、菜单栏和“一键清理”

### 7.1 当前 UI

SparkClean 的主窗口采用左侧栏：

- Dashboard；
- 9 个清理类别；
- Uninstaller、Duplicate Finder、Maintenance、Startup Items、Time Machine、Disk Map、Storage Insights 等工具。

Dashboard 扫描后显示磁盘摘要、Quick Clean 提示、统计卡、最大类别和类别网格；顶部有 Clean、Rescan 和更多菜单。详细类别页仍需要选择类别/条目后再清理。

直接来源：

- [主导航与工具列表](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/ContentView.swift#L17-L118)
- [侧栏类别与工具](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/ContentView.swift#L250-L365)
- [Dashboard 和 Clean/Rescan 操作](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/ContentView.swift#L442-L590)
- [Quick Clean 只执行 Select Safe Only](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/ContentView.swift#L616-L657)

### 7.2 它并非真正的一键清理

“Quick Clean Available” 按钮只会选择 Safe 类别。用户仍需：

1. 点击 Select Safe Only；
2. 点击 Clean；
3. 在较长的确认 sheet 中查看分类、风险、恢复说明、免责声明；
4. 再点击 Move to Trash / Clean Selected。

因此它适合作为安全机制参考，但**不适合把整套 UI 直接搬进希望更简洁的 OneDisk**。

直接来源：

- [Quick Clean 选择逻辑](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/ContentView.swift#L616-L657)
- [完整确认 sheet](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/ContentView.swift#L835-L1164)

### 7.3 菜单栏与自动化

菜单栏图标默认关闭，开启后只有：

- Open SparkClean
- Scan Now
- Open Trash
- Quit SparkClean

截至所审阅提交，在 Settings/App 场景中没有找到定时扫描、开机登录启动或菜单栏直接清理；只有启动时检查更新、启动视频、Trash Monitor 和显示菜单栏图标等设置。

直接来源：

- [可选 MenuBarExtra 与菜单动作](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/SparkCleanApp.swift#L12-L203)
- [General 设置项](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/SettingsView.swift#L240-L330)

### 7.4 增长历史

SparkClean v1.4.0 的 Storage Insights 会对一组静默增长的数据仓库按天记录大小：每个项目每天一条，默认保留 365 天；不完整或不可访问的测量不会写入历史。它是独立、只读、手动触发的受控测量，不是完整目录树的定时快照/增量扫描。

OneDisk 已经有完整扫描快照、增长比较和定时扫描，因此没有理由用 SparkClean 的较窄历史系统替换它。

直接来源：

- [Storage Insights 的只读定位与历史模型](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/StorageInsights.swift#L1-L107)
- [监控项目清单](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/StorageInsights.swift#L108-L175)
- [受限、clone-aware 测量与完整性门](https://github.com/georgekhananaev/spark-clean/blob/bf73ef16cd8ecb93ca07252b4ef1cc6498443019/SparkClean/StorageInsights.swift#L202-L318)

## 8. 若取得许可，可复用代码的边界

即使取得 MIT/书面许可，也不建议整体移植。推荐边界如下：

| 上游部分 | 技术可复用性 | 建议 |
|---|---:|---|
| `DeletionPolicy.swift` | 高 | 概念完整，但需要与 OneDisk 的 `TrashSafetyPolicy` 合并，避免两套安全真相。 |
| `FileRemover.swift` | 中高 | 删除时身份复核、allowlist、iCloud/volume 防护和管理员复核值得借鉴；应改造成 OneDisk 的单一执行器。 |
| `CleanupManifest.swift` | 中高 | 可作为 Restore Last Cleanup 设计参考；需接入 OneDisk 自己的路径/快照身份模型。 |
| `DeletionAuditLogger.swift` | 高 | 模块较独立，可参考有界日志、权限和实际结果记录。 |
| `DiskSizeAccounting.swift` | 中 | OneDisk 已有 hard-link/APFS accounting，不能引入第二套口径。 |
| `ScanDefinition` 固定路径清单 | 中 | 可作为需求清单；不应复制含 SwiftUI、文案、路径闭包的实现。 |
| `CleanupManager.swift` | 低 | 4,800 行职责过多，与 OneDisk 扫描/状态架构冲突。 |
| `ContentView`/Dashboard/确认页 | 低 | OneDisk 的产品目标更简洁，直接移植会复制 SparkClean 的信息密度。 |
| Uninstaller / Duplicate Finder / Maintenance | 低（第一阶段） | 范围过大、风险面显著扩大，不应阻塞核心“安全一键清理”。 |
| `StorageInsights.swift` | 低 | OneDisk 已有更完整的历史快照和增长分析。 |

## 9. 与 OneDisk 整合的具体风险

| 风险 | 等级 | 说明 |
|---|---:|---|
| 许可证不兼容 | **阻断** | SparkClean 非商业许可证不能直接进入 OneDisk MIT 代码库。 |
| 双重扫描真相 | 高 | SparkClean 自己重新遍历文件系统；OneDisk 已有完整快照和增量扫描。两套结果会出现大小、权限、时间点和选择状态不一致。 |
| 双重删除安全策略 | 高 | OneDisk 已有 `TrashSafetyPolicy`、`CleanupSafetyGuard` 和废纸篓流程；并存会导致不同入口保护规则不同。 |
| 权限与发布 | 高 | Apple Events、管理员提示、Full Disk Access、Hardened Runtime、公证都需要重新建模和测试。 |
| UI 复杂度 | 高 | SparkClean 的 9 类别 + 7 工具侧栏和长确认页，与 OneDisk 要求的清理优先、低认知负担相反。 |
| 多语言 | 高 | SparkClean 当前没有可直接用的翻译，所有新增文案仍需覆盖 OneDisk 六种语言。 |
| 安全口径 | 高 | “Safe” 仍可能影响当前运行应用、导致大规模重新下载或破坏本地开发状态；不能简单把上游 safe 标签当作 OneDisk 自动清理授权。 |
| 大小口径 | 中高 | APFS clone、hard link、purgeable space、CLI reclaimable 与文件 allocated size 不同；清理前后必须用 OneDisk 的同一口径复核。 |
| 维护成本 | 中高 | 浏览器、Xcode、包管理器和应用路径会变化；固定路径 catalog 需要持续验证。 |
| 测试覆盖 | 中 | 上游安全单测较多，但 CI 未覆盖 UI 自动化，也不能证明在 OneDisk 权限、签名和多语言环境下安全。 |

OneDisk 当前已经具备：

- `CleanupCatalog` / `CleanupAdvisor` / `CleanupAnalysisService`
- `CleanupSafetyGuard`（BSD 3-Clause 的 Mac Sai 派生实现）
- `TrashSafetyPolicy`
- Discard Pile 复核与移到废纸篓
- 完整扫描快照、增量重扫、增长历史和定时扫描

因此更合理的是扩展 OneDisk 的现有边界，而不是嵌入第二个清理应用。相关本地文件：

- [`CleanupCatalog.swift`](../../OneDisk/CleanupKit/CleanupCatalog.swift)
- [`CleanupAdvisor.swift`](../../OneDisk/CleanupKit/CleanupAdvisor.swift)
- [`CleanupSafetyGuard.swift`](../../OneDisk/CleanupKit/CleanupSafetyGuard.swift)
- [`TrashSafetyPolicy.swift`](../../OneDisk/Models/TrashSafetyPolicy.swift)
- [`CleanupWorkspaceView.swift`](../../OneDisk/Features/Cleanup/CleanupWorkspaceView.swift)
- [`DiscardPileReviewSheet.swift`](../../OneDisk/Features/DiscardPile/DiscardPileReviewSheet.swift)

## 10. 推荐整合方式

### 10.1 产品结构

建议把 OneDisk 的主导航改为清晰可见的三个一级入口，而不是三个难发现的小图标：

1. **清理**（默认主页）
2. **空间**
3. **增长**

经典 Radix 视图继续放在“空间”的视图切换菜单中。右侧信息面板默认只显示名称、大小、路径和常用操作；权限失败、inode、父目录占比、扫描元数据等放入“详细信息”折叠区。

### 10.2 “一键清理”的正确含义

推荐将“一键”设计成一个主要任务入口，而不是跳过安全确认：

1. 首页自动呈现“可安全清理 X GB”；
2. 主按钮：**安全清理 X GB**；
3. 点击后只出现一张精简确认卡：总大小、类别数量、会关闭的应用、全部移到废纸篓；
4. 第二次确认后执行；
5. 完成后展示“实际移到废纸篓 X GB”，并提供恢复/打开废纸篓。

Review 和 Protected 不进入默认一键清理：

- **Safe**：默认选择，但仍须经过总确认；
- **Review**：折叠在“更多可清理项”，用户逐项选择；
- **Protected**：只读展示，永不加入清理计划。

### 10.3 实现架构

在 OneDisk 内独立实现以下单一数据流：

```text
OneDisk ScanSnapshot
    → CleanupAdvisor（规则匹配）
    → CleanupPlan（Safe / Review / Protected）
    → LivePreflight（运行进程、权限、路径身份、挂载状态）
    → CleanupReview（精简确认）
    → CleanupExecutor（统一安全门，仅移到废纸篓）
    → CleanupReceipt（实际结果、错误、恢复 manifest、报告）
```

具体建议：

1. 扩展 `CleanupCatalog`，先加入高价值、低风险、可再生成的缓存类别；
2. 候选必须来自当前完整 `ScanSnapshot`，避免 SparkClean 式的第二次独立扫描；
3. 新增统一 `CleanupPlan`，UI 不再要求用户逐条“加入清理列表”；
4. 新增单一 `CleanupExecutor`，复用并加强 `TrashSafetyPolicy`/`CleanupSafetyGuard`；
5. 执行前按 device + inode/类型复核，拒绝 symlink escape、外置盘、云文件和已变化路径；
6. 默认永远移到废纸篓；第一阶段不提供永久删除开关；
7. 对 Docker、Ollama、Homebrew、simctl 等必须使用官方命令的目标，使用独立 command strategy，不伪装成普通文件删除；
8. 记录实际成功结果和 bounded restore manifest，清理后用相同大小口径重扫/复核；
9. Full Disk Access 被拒绝的路径不要在主界面逐条堆叠；显示“有 N 个位置未扫描”，详细列表放入折叠区；
10. 所有新增文案同步补齐 `en`、`de`、`es`、`fr`、`it`、`zh-Hans`。

### 10.4 分阶段范围

**阶段 A：可发布的安全清理首页**

- Xcode DerivedData（带时间阈值）
- CoreSimulator 日志（不删除 device/runtime）
- Homebrew、npm、Yarn 下载缓存
- 浏览器纯缓存（运行中应用硬阻断）
- Playwright 旧浏览器版本（带进程检查和版本保留）
- 精简确认、废纸篓、实际结果、恢复 manifest

**阶段 B：需要复核或官方命令的类别**

- pnpm、Docker、Ollama、simctl、Homebrew cleanup
- 大文件、旧安装包、重复文件
- 每个 strategy 独立测试、独立风险文案

**阶段 C：高风险工具**

- 应用卸载器
- Startup Items
- Time Machine 管理
- 永久删除

这些不应和第一阶段的一键安全清理同时进入主路径。

## 11. 最终建议

1. **不要把 SparkClean 作为源码依赖或整仓整合。**
2. **不要在未取得作者书面授权前复制其 Swift 文件、文案、图标或测试。**
3. 采用 OneDisk 现有 MIT/BSD-compatible 基础，独立实现 SparkClean 启发的规则分级、运行应用阻断、路径身份复核、恢复 manifest 和审计报告。
4. UI 上让“清理”成为默认主页；“空间”和“增长”成为清晰的一级导航；右侧详细信息默认折叠。
5. “一键清理”只覆盖可再生成、精确匹配、可恢复的项目，且保留一次简洁确认。
6. 如果仍希望直接复用 SparkClean，实现前先联系作者取得明确的 MIT 双重许可；未取得前，许可证是阻断项。
