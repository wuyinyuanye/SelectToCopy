# SelectToCopy

一个轻量 macOS 菜单栏工具，用来把当前选中的文本复制到剪贴板。

## 来源说明

本项目基于 [hindraxxx/select-to-copy](https://github.com/hindraxxx/select-to-copy) 修改而来。

主要修改：

- 中文菜单和中文权限提示
- 补充 App 图标和标准 `.app` 包信息
- 增加单实例保护，避免菜单栏出现多个图标
- 增加 Codex Desktop fallback 支持
- 增加“按一下 Ctrl，选中后复制”模式，减少无意污染剪贴板

## Features

- 自动复制当前前台 App 的选中文本
- 可切换为“按一下 Ctrl，选中后复制”模式
- 避免重复写入相同剪贴板内容
- 菜单栏权限检查、开机启动、退出控制
- 可选 **开机自动启动**（macOS 13+）

## Install (Homebrew)

```bash
brew tap hindraxxx/tap
brew install --cask hindraxxx/tap/select-to-copy
```

If you already have an existing app at `/Applications/SelectToCopy.app`, either remove it first or install to your user Applications folder:

```bash
brew install --cask hindraxxx/tap/select-to-copy --appdir="$HOME/Applications"
```

## First Launch Setup

1. Launch the app.
2. Open `System Settings > Privacy & Security > Accessibility`.
3. Enable **SelectToCopy**.
4. Click the menu bar icon and run **Check Accessibility Permissions** once.

Without Accessibility permission, the app will run in limited mode and will not capture selections.

## Usage

- 默认模式：选中文本后自动复制。
- “按一下 Ctrl，选中后复制”模式：先按一下 `Ctrl`，5 秒内选中一次文本会自动复制一次。
- 粘贴仍使用系统快捷键 `Cmd+V`。

## Build From Source

```bash
swift build
swift run SelectToCopy
```

Note: when running with `swift run`, macOS may request Accessibility permission for your terminal app (Terminal/iTerm/Warp) instead of `SelectToCopy`.

### Fallback: build directly with `swiftc` (no SwiftPM)

If `swift build` fails with a SwiftPM manifest link error
(`Undefined symbols ... PackageDescription.Package`), the SwiftPM manifest
toolchain is broken. You can still compile the sources directly:

```bash
swiftc -O Sources/SelectToCopy/*.swift -o SelectToCopy \
  -framework Cocoa -framework ApplicationServices -framework ServiceManagement \
  -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist \
  -Xlinker Sources/SelectToCopy/Resources/Info.plist
```

The `-sectcreate` flags embed `Info.plist` into the binary, matching what the
SwiftPM linker settings do.

#### Toolchain note: `redefinition of module 'SwiftBridging'`

If *any* Swift compile fails with `error: redefinition of module 'SwiftBridging'`,
the Command Line Tools install has a stale duplicate modulemap. Check for two
files defining the same module:

```bash
ls -la "$(xcode-select -p)/usr/include/swift/"*.modulemap
```

If both `module.modulemap` (older) and `bridging.modulemap` (newer) exist,
disable the stale one:

```bash
sudo mv "$(xcode-select -p)/usr/include/swift/module.modulemap" \
        "$(xcode-select -p)/usr/include/swift/module.modulemap.disabled"
```

Reinstalling the Command Line Tools (`sudo rm -rf /Library/Developer/CommandLineTools && xcode-select --install`) also fixes it.

## Package a .app and .dmg Locally

```bash
mkdir -p dist/SelectToCopy.app/Contents/MacOS
mkdir -p dist/SelectToCopy.app/Contents/Resources
swiftc -target arm64-apple-macosx12.0 -module-cache-path /private/tmp/selecttocopy-module-cache \
  -O Sources/SelectToCopy/*.swift \
  -o dist/SelectToCopy.app/Contents/MacOS/SelectToCopy \
  -framework Cocoa -framework ApplicationServices -framework ServiceManagement \
  -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist \
  -Xlinker Sources/SelectToCopy/Resources/Info.plist
cp Sources/SelectToCopy/Resources/Info.plist dist/SelectToCopy.app/Contents/Info.plist
cp /System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/ClippingText.icns dist/SelectToCopy.app/Contents/Resources/AppIcon.icns
codesign --force --deep --sign - dist/SelectToCopy.app

mkdir -p dist/dmg-root
cp -R dist/SelectToCopy.app dist/dmg-root/
hdiutil create -volname "SelectToCopy" -srcfolder dist/dmg-root -ov -format UDZO dist/SelectToCopy-macos-arm64.dmg
```

## Release

- App releases: `https://github.com/hindraxxx/select-to-copy/releases`
- Homebrew tap: `https://github.com/hindraxxx/homebrew-tap`
