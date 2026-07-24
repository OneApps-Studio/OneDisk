# OneDisk 发布流程 / Release Process

## 中文

发布脚本会执行 Release 构建、Developer ID 签名验证、App 与 DMG 两次 Apple 公证、票据装订、Gatekeeper 校验和 SHA-256 生成：

```bash
scripts/package-release.sh 0.3.0
```

运行前需要：

- Xcode 中可用的 `Developer ID Application` 证书；
- `asc auth status` 显示有效的 App Store Connect API 凭据；
- 项目版本号与传入脚本的版本号一致。

产物写入 `releases/`，该目录不会提交到 Git。发布 GitHub Release 前仍需运行完整 `swift test`，并在真实应用中检查空间分析、增长、清理、多磁盘切换和报告导出。测试清理流程时必须使用专门创建的临时目录，不得拿真实用户缓存做破坏性测试。

## English

The release script performs a Release build, Developer ID verification, separate Apple notarization for the app and DMG, ticket stapling, Gatekeeper assessment, and SHA-256 generation:

```bash
scripts/package-release.sh 0.3.0
```

Before running it, make sure:

- a `Developer ID Application` identity is available to Xcode;
- `asc auth status` reports valid App Store Connect API credentials;
- the project version matches the version passed to the script.

Artifacts are written to the Git-ignored `releases/` directory. Before publishing a GitHub Release, also run the complete `swift test` suite and exercise storage analysis, growth, cleanup, volume switching, and report export in the real app. Destructive cleanup tests must use purpose-built temporary fixtures rather than real user caches.
