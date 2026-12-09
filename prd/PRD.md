# Classic macOS (macOS 15.5.7 经典体验还原) 需求文档 (PRD)

## 1. 背景与目标

在升级至 macOS 27.2.1 后，系统移除了经典的**启动台 (Launchpad)**，同时窗口左上角的**红黄绿交通灯控制按钮 (Traffic Lights)** 视觉风格发生了较大变化。

本项目 `ClassicMacOS` 是一款使用 **Swift 6 + SwiftUI + AppKit** 原生开发的 macOS 常驻工具应用，旨在**无需关闭 SIP (System Integrity Protection)** 的前提下，安全、流畅地还原 macOS 15.5.7 的两项核心体验：

1. **经典启动台 (Classic Launchpad)**：全屏毛玻璃背景、7×5 应用网格、分页切换、实时模糊搜索、点击启动应用、右键显示访达路径、全局快捷键（默认 `Option + Space` / `F4`）与菜单栏/Dock 图标唤起。
2. **经典 15.5.7 窗口交通灯按钮 (Classic Traffic Lights)**：基于 macOS Accessibility API (`AXUIElement`)，在所有第三方及系统应用窗口左上角精准覆盖渲染 15.5.7 风格的经典微渐变拟物红/黄/绿圆形按钮（支持失焦灰态、悬停显示 `×` / `−` / `⤢` 符号、点击代理执行原生窗口关闭/最小化/全屏缩放动作）。

---

## 2. 系统架构

```mermaid
flowchart TD
    App[ClassicMacOSApp\nMenuBarExtra + AppDelegate] --> Store[AppSettingsStore\nUserDefaults 持久化]
    App --> Hotkey[GlobalHotkeyManager\nCarbon EventHotKey]
    App --> Launchpad[LaunchpadWindowController\n全屏 Borderless NSPanel]
    App --> Traffic[TrafficLightsCoordinator\nAXUIElement 窗口追踪]

    Launchpad --> Scanner[ApplicationScanner\n扫描 /Applications 等目录]
    Launchpad --> LPView[LaunchpadView\nSwiftUI 网格 / 分页 / 搜索]

    Traffic --> AX[AccessibilityService\n获取前台/可见窗口与按钮坐标]
    Traffic --> Overlay[TrafficLightOverlayPanel\n无焦点悬浮 NSPanel]
    Overlay --> TLView[ClassicTrafficLightsView\n15.5.7 经典红黄绿按钮渲染]
```

---

## 3. 核心功能规格

### 3.1 经典启动台 (Launchpad)
- **应用扫描**：自动扫描 `/Applications`、`/System/Applications`、`~/Applications` 下的 `.app` 包，提取本地化名称、`BundleIdentifier` 与原生 `NSImage` 图标，按名称排序并缓存。
- **视觉还原**：
  - 全屏覆盖当前活跃屏幕（含菜单栏与 Dock 层级，`.screenSaver` / `.mainMenu + 1` 级别）。
  - 底层采用 `NSVisualEffectView` (`.fullScreenUI` / `.hudWindow` 模糊材质) + 柔和暗角渐变，还原 15.5.7 磨砂玻璃质感。
  - 顶部居中胶囊搜索框，输入即实时过滤；按 `Esc` 或点击空白区域平滑淡出关闭。
  - 中部 `7 列 × 5 行` 图标网格，支持键盘方向键/左右翻页、触控板/鼠标滚轮翻页及底部经典圆点分页指示器。
- **交互体验**：
  - 点击图标立即通过 `NSWorkspace.shared.openApplication` 启动目标应用并关闭启动台。
  - 支持全局快捷键切换显示/隐藏（默认 `Option + Space`）。

### 3.2 经典 15.5.7 交通灯按钮 (Traffic Lights)
- **技术方案（免关 SIP）**：
  - 启动时检测 `AXIsProcessTrusted()`，若未授权则在设置面板提供一键跳转“系统设置 → 隐私与安全性 → 辅助功能”的引导按钮。
  - 监听 `NSWorkspace` 应用切换通知及 `AXObserver`（窗口移动、缩放、焦点变化、创建/销毁），辅以低开销自适应节流同步，追踪当前活跃应用窗口的 `AXCloseButton`、`AXMinimizeButton`、`AXFullScreenButton` 屏幕坐标。
  - 在对应位置放置透明、无标题栏、不抢占焦点的悬浮 `NSPanel` (`nonactivatingPanel`)，精准覆盖原生按钮区域。
- **15.5.7 视觉细节还原**：
  - 直径 `12pt`，间距 `8pt`（或自动贴合目标窗口实际按钮几何位置）。
  - **激活态**：经典高饱和度微立体渐变 + 细微内描边高光（红 `#FF5F57`、黄 `#FEBC2E`、绿 `#28C840`），还原 15.5.7 圆润通透质感。
  - **悬停态**：鼠标移入按钮组时，三个按钮同步浮现深色微雕符号（`×`、`−`、`⤢`），按下时有轻微变暗反馈。
  - **失焦态**：当窗口非活跃时自动切换为柔和浅灰。
- **点击代理**：
  - 点击红/黄/绿按钮时，直接调用对应按钮的 `AXUIElementPerformAction(btn, kAXPressAction)`，完整保留原生的关闭、最小化与全屏/缩放行为。

### 3.3 菜单栏常驻与偏好设置
- 使用 macOS 原生 `MenuBarExtra` 常驻菜单栏，提供：
  - 打开启动台
  - 一键开启/关闭“经典交通灯按钮”
  - 刷新应用列表
  - 打开偏好设置窗口（权限状态检查、功能开关、开机自启提示、预览效果对比）
  - 退出应用

---

## 4. 目录结构规划

```text
classic-macos/
├── Package.swift
├── prd/
│   └── PRD.md
├── scripts/
│   └── build_app.sh              # 一键构建 ClassicMacOS.app 打包脚本
├── Sources/
│   └── ClassicMacOS/
│       ├── App/
│       │   ├── ClassicMacOSApp.swift
│       │   ├── AppDelegate.swift
│       │   └── AppSettings.swift
│       ├── Launchpad/
│       │   ├── AppItem.swift
│       │   ├── ApplicationScanner.swift
│       │   ├── LaunchpadViewModel.swift
│       │   ├── LaunchpadView.swift
│       │   └── LaunchpadWindowController.swift
│       ├── TrafficLights/
│       │   ├── TrafficLightModels.swift
│       │   ├── AccessibilityService.swift
│       │   ├── ClassicTrafficLightsView.swift
│       │   ├── TrafficLightOverlayPanel.swift
│       │   └── TrafficLightsCoordinator.swift
│       ├── Hotkey/
│       │   └── GlobalHotkeyManager.swift
│       └── Settings/
│           └── SettingsView.swift
└── Tests/
    └── ClassicMacOSTests/
        └── ClassicMacOSTests.swift
```

---

## 5. 验证与测试计划
1. **单元测试 (`swift test`)**：
   - 验证 `LaunchpadViewModel` 的分页计算、搜索过滤与边界条件（空列表、页码越界）。
   - 验证 `TrafficLightGeometry` 坐标系转换（AX 屏幕左上角原点 → AppKit 屏幕左下角原点）的准确性。
   - 验证 `AppSettings` 持久化读写逻辑。
2. **构建与运行验证 (`swift build` & `scripts/build_app.sh`)**：
   - 验证 Swift 6 严格并发模式下零错误编译通过。
   - 生成可独立双击运行的 `dist/ClassicMacOS.app`。
