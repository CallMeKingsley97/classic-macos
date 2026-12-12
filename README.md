# Classic macOS

A lightweight, native **Swift 6 + SwiftUI + AppKit** macOS utility that restores two beloved classic macOS 15.5.7 experiences on newer macOS releases (such as macOS 27.2.1) — **without disabling SIP (System Integrity Protection)**.

## Features

### 1. Classic 15.5.7 Launchpad
- **Full-screen frosted glass UI** powered by `NSVisualEffectView` with subtle radial vignette.
- **Fast app discovery & icon caching**: scans `/Applications`, `/System/Applications`, `/System/Applications/Utilities`, and `~/Applications` with an in-memory `AppIconCache` (`~19 μs` hot lookup for a 35-app page).
- **Smooth navigation**: supports two-finger trackpad swipe, mouse scroll wheel, keyboard `←` / `→` arrows, pagination dots, and instant live search.
- **Global shortcut**: toggle anywhere with **`Option (⌥) + Space`** or from the menu bar.

### 2. Classic 15.5.7 Window Traffic Lights
- **SIP-safe overlay engine**: uses macOS Accessibility API (`AXUIElement`) to track the frontmost window's close, minimize, and zoom/full-screen buttons and renders a non-activating floating overlay right on top of them.
- **Authentic 15.5.7 styling**: glossy red / yellow / green spherical gradients with subtle inner borders, hover glyphs (`×`, `−`, `⤢`), and dimmed inactive state.
- **Native action proxying**: clicking any classic button invokes `AXUIElementPerformAction(kAXPressAction)` directly on the underlying native window button.

### 3. Menu Bar Utility & Preferences
- Appears in the Dock while running, with a custom multi-resolution app icon. Opening the app or clicking its Dock icon shows Classic Launchpad.
- Keeps the menu bar controls available after dismissing Launchpad.
- Configurable Launchpad grid dimensions, always-show-glyphs toggle, live preview, and one-click Accessibility permission shortcut.

---

## Requirements

- macOS 14.0+ (Apple Silicon / Intel)
- Swift 6.0+ / Xcode 16+ (for building from source)

---

## Installation & Build

### Download Prebuilt DMG (Recommended)

Download the latest `ClassicMacOS-vX.Y.Z.dmg` from [GitHub Releases](https://github.com/CallMeKingsley97/classic-macos/releases), open the `.dmg`, and drag **ClassicMacOS.app** into **Applications**.

### Build from Source

```bash
git clone https://github.com/CallMeKingsley97/classic-macos.git
cd classic-macos
bash scripts/build_dmg.sh 1.0.0
open dist/ClassicMacOS-v1.0.0.dmg
```

The app icon is included in `Resources/AppIcon.icns`. To regenerate all icon sizes from the editable AppKit vector artwork, run `bash scripts/build_icon.sh`.

To build a Universal Binary (`arm64` + `x86_64`):

```bash
UNIVERSAL=1 bash scripts/build_dmg.sh 1.0.0
```

### Automated Releases

Pushing a semantic version tag matching `vX.Y.Z` (e.g. `v1.0.0`) automatically triggers the GitHub Actions workflow ([release.yml](.github/workflows/release.yml)) to run tests, build a Universal `.dmg` + `.sha256`, and publish a GitHub Release:

```bash
git tag v1.0.0
git push origin v1.0.0
```

### Run Unit Tests

```bash
swift test
```

---

## Permissions

- **Classic Launchpad**: works out of the box with no special permissions required. Press `Option (⌥) + Space` to open.
- **Classic Traffic Lights**: requires **Accessibility** permission so the app can read window button coordinates and forward clicks.
  1. Click the **Classic macOS** icon in the menu bar → **Preferences…**
  2. Click **Grant Access** (opens *System Settings → Privacy & Security → Accessibility*)
  3. Enable **ClassicMacOS**.

---

## Project Structure

```text
classic-macos/
├── Package.swift
├── README.md
├── prd/
│   └── PRD.md
├── scripts/
│   └── build_app.sh
├── Sources/
│   ├── ClassicMacOS/
│   │   └── ClassicMacOSApp.swift
│   └── ClassicMacOSCore/
│       ├── App/
│       ├── Hotkey/
│       ├── Launchpad/
│       ├── Settings/
│       └── TrafficLights/
└── Tests/
    └── ClassicMacOSTests/
        └── ClassicMacOSTests.swift
```

---

## License

MIT
