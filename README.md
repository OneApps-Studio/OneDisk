<div align="center">
  <img src="./icon.png" alt="OneDisk" width="180">
</div>

<h1 align="center">OneDisk</h1>

<p align="center">A native macOS disk analyzer that shows what is large, what is growing, and what is safe to review.</p>

OneDisk is a free, open-source SwiftUI app for macOS 14 and later. It is a substantial fork of [Radix](https://github.com/colinvkim/Radix), with a new navigation model, daily growth history, a conservative cleanup advisor, menu bar status, scheduled scans, and reports designed for Codex or another AI agent. The focused OneDisk layout is the default, while the original full-depth Radix treemap/sunburst and file table remain available as Classic Radix View.

## What OneDisk adds

- A focused three-column workspace: folders by size, an interactive one-level Treemap, and a concise inspector.
- Breadcrumb navigation. Enter a folder to redraw the list and Treemap for that folder instead of rendering the whole hierarchy at once.
- Daily local growth snapshots with baseline selection, increase/decrease lists, and a Treemap whose area represents positive growth.
- A conservative Cleanup workspace. Known regenerable caches can be added to a review list; personal data, source code, Xcode Archives, simulator devices, Codex sessions, Downloads, and Trash are protected.
- Markdown or text reports with previous size, current size, delta, modification evidence, and cleanup risk.
- Copy Report and Copy & Open Codex actions.
- Menu bar free-space status, launch-at-login support, and opt-in scheduled scans.
- Quick Look, Reveal in Finder, Copy Path, Open, Add to Cleanup, and Move to Trash actions from the list, Treemap, inspector, and context menus.

OneDisk never performs background cleanup. Scheduled work scans and records history only. File removal always requires an explicit user action and uses the macOS Trash flow. Cleanup candidate validation includes an adapted, BSD-licensed safety guard from [Mac Sai](https://github.com/iliyami/MacSai); OneDisk keeps its own stricter protected-data catalog and does not embed Mac Sai's broader cleaning engine.

## Install

Download the latest DMG from [GitHub Releases](https://github.com/OneApps-Studio/OneDisk/releases/latest), open it, and drag OneDisk to Applications.

OneDisk currently requires macOS Sonoma 14 or later.

## Build and test

OneDisk requires Xcode 26 or later with Swift 6.2+.

```bash
git clone https://github.com/OneApps-Studio/OneDisk.git
cd OneDisk
swift test
xcodebuild \
  -project OneDisk.xcodeproj \
  -scheme OneDisk \
  -configuration Debug \
  -destination 'platform=macOS' \
  build
```

`OneDiskCore` intentionally has no external package dependencies. The complete app is built by `OneDisk.xcodeproj`.

## Project structure

```text
OneDisk/
├── OneDisk/
│   ├── App/                 # App scenes, menu bar, login and scheduling
│   ├── CleanupKit/          # Conservative cleanup catalog and advisor
│   ├── Features/            # Workspace, growth, cleanup, reports and settings
│   ├── Models/              # Scan tree, history and growth models
│   ├── Services/            # Scanner, comparison, persistence and reports
│   └── ViewModels/          # Main-actor app and navigation state
├── OneDiskCoreTests/
├── Package.swift
└── OneDisk.xcodeproj/
```

## Privacy

Scans and growth history remain on the Mac. Reports are generated locally. “Copy & Open Codex” copies the report to the pasteboard and activates Codex; OneDisk does not upload the report itself.

macOS may require Full Disk Access to scan protected locations. OneDisk keeps the original permission guidance and reports paths it could not read.

## Attribution

OneDisk is based on [Radix](https://github.com/colinvkim/Radix) by Colin Kim and adapts Mac Sai's cleanup path safety guard. The original MIT and BSD notices are preserved. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## License

[MIT](LICENSE). Contributions are welcome.
