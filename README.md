# 强迫症贴膜 (OCD Screen Protector)

> **一款不到 0.2 MB 的极简原生贴膜辅助工具** —— 打开即可在屏幕真实物理边缘画出精准对位轮廓，擦屏不误触、贴歪一眼看穿、贴完直接定量测黑边挡没挡屏。

---

## 第一部分：它是干嘛的？解决什么问题？

自己给手机贴膜（尤其是极窄边框的黑边膜、3D 热弯膜、UV 胶水膜）时，经常遇到几个让人抓狂的问题：

- **擦屏幕总是误触乱跳**：在相册里全屏看一张对位图，湿巾一擦、除尘贴一拍，页面就缩回去了；
- **满网找对应机型的测试图**：不同手机的 R 角弧度、灵动岛/挖孔位置都不一样，网上的静态图往往被压缩发虚或对不齐；
- **清灰、对位、验黑边来回切**：清完灰再摸屏幕切图又把玻璃摸脏；贴完也不知道黑边到底吃掉了几毫米屏幕。

**「强迫症贴膜」把整套流程收进一个开箱即用的极简工具里：**

![痛点与解决方案对比](docs/images/hero-overview.svg)

### 三大核心界面

![三大核心界面一览](docs/images/screens-showcase.svg)

### 极简 3 步贴出零挡屏好膜

1. **打开即预览**：首页背景就是实时紧贴你手机物理边缘的 **R 角 + 灵动岛/挖孔轮廓线**，可直接一键选线色（白 / 荧光绿 / 红）、线宽（`1px / 2px / 3px`）以及是否打开 **十字水平仪**（贴 UV 膜防胶水流偏）。
2. **点击「进入贴膜模式」一屏搞定**：
   - 自动提亮屏幕并锁定常亮，**屏内屏蔽所有单指点击与擦拭滑动**，放心拿酒精棉和除尘贴擦；
   - 画面 99% 面积本身就是 OLED 纯黑，绝大多数人直接一屏完成清灰 + 悬空对位 + 落膜；
   - 想消除边角细线眩光做 **100% 纯黑终极查灰**？**按一下任意音量键**即可免触碰秒隐线条，再按一下恢复；
   - 贴完后 **双指静止长按屏幕 1 秒**（或 1.2 秒内连按 3 次音量键）退出，系统亮度与音量自动还原。
3. **点击「贴后验收」定量验货**：
   - **挡屏标尺**：自动按本机真实 PPI 画出四周 `1 / 2 / 4 / 6 / 8 px` 彩色参考线并换算毫米（`mm`），最外圈 `1px` 绿线完整可见 = **零挡屏**；
   - **纯白照气泡**：一键最高亮度纯白屏，微小气泡、白边、彩虹纹无所遁形。

### 如何下载并安装（iOS 侧载 + Android 直装）

> **无 Mac / 无 Android Studio 也能装**：本仓库通过 GitHub Actions 云端自动构建 **iOS 未签名 `.ipa`（~180 KB）** 与 **Android 可安装 `.apk`（~932 KB）**。

- **Android（Android 8.0+，推荐 Android 12+ 享原生 R 角与挖孔路径）**：
  1. 进入 **[Build Android APK](../../actions/workflows/android-apk.yml)** 最新一次绿色构建；
  2. 在底部 **Artifacts** 下载 `OCDScreenProtector-android-apk`，解压得到 `OCDScreenProtector-android.apk` 直接安装即可。
- **iOS（iOS 16.0+ 侧载，兼容巨魔与 iPhone 16 Pro / iOS 27）**：
  1. 进入 **[Build iOS Unsigned IPA](../../actions/workflows/ios-sideload-ipa.yml)** 最新一次绿色构建；
  2. 下载 `OCDScreenProtector-sideload-ipa` 解压得到 `OCDScreenProtector-sideload-unsigned.ipa`；
  3. **TrollStore（巨魔用户）**直接导入永久免签；**Sideloadly / AltStore / SideStore** 用免费 Apple ID 签名装机后信任证书即可。
- **HarmonyOS NEXT（纯血鸿蒙 5.0+）**：使用华为 **DevEco Studio 5.0+** 打开仓库内 `ohos/` 目录签名编译 `.hap` 即可真机运行。

---

## 第二部分：技术架构与使用细节

### 1. 多端推进规划（纯原生 Monorepo）

本应用界面极简（仅 3 页），核心价值几乎全在底层屏幕几何、物理像素对齐、按键拦截与防误触系统能力上，因此采用 **各端纯原生 Monorepo**，保证极致轻量化与零妥协的硬件贴合度：

| 平台目录 | 技术栈 | 当前状态 | 包体参考 | 核心原生优势 |
| :--- | :--- | :--- | :--- | :--- |
| `ios/` | SwiftUI + UIKit + XcodeGen | **M1 已完成（云端出 `.ipa`）** | **~180 KB** | 连续曲率 Squircle R 角、侧载直读 `_displayCornerRadius` 与无感锚点音量键 |
| `android/` | Kotlin + Jetpack Compose | **M2 已完成（云端出 `.apk`）** | **~932 KB** | Android 12+ 原生 `RoundedCorner` + `DisplayCutout.getCutoutPath()`、真正无弹窗音量键拦截 |
| `ohos/` | ArkTS + ArkUI | **M3 源码已完成** | ~1 MB | 原生 `@ohos.display.getCutoutInfo()` 与 `@kit.SensorServiceKit` |

### 2. 分发渠道与能力自动裁剪矩阵

遵循 **能力驱动裁剪（Capability-Driven UI）** 原则：当前设备或渠道不支持的选项在界面中彻底隐藏，绝不展示无效开关。

| 能力 | iOS 侧载版（`Sideload`） | iOS 上架版（`AppStore`） | Android（已完成） | HarmonyOS NEXT（已完成） |
| :--- | :--- | :--- | :--- | :--- |
| **R 角曲率来源** | 直读硬件 `_displayCornerRadius` + 机型表兜底 | 机型精确圆角表（零私有 API） | `Display.getRoundedCorner()` | 系统圆角 / 通用兜底 |
| **免触控显隐线条** | **按任意音量键**（默认）/ 轻敲桌面两下 | **轻敲桌面两下**（零权限）+ 规划离线语音 & Action Button | **按任意音量键**（原生拦截不弹条） | **按任意音量键** |
| **编译期代码隔离** | 定义 `SIDELOAD_BUILD` 宏 | **完全不编入**音量键监听与私有 KVC 代码 | — | — |
| **强力防退（防抹布猛擦）** | 内置 3 步「引导式访问」指南 | 同左 | 高级可选 `startLockTask()` 屏幕固定 | 不展示无效入口 |

### 3. 关键工程实现细节（iOS）

- **物理像素精确对齐**：使用 `@Environment(\.displayScale)` 按 `physicalPx / displayScale` 计算线宽，并以 `RoundedRectangle(style: .continuous).strokeBorder(...)` 向内严格描边，内缩偏移时同步等比收缩半径保持绝对同心。
- **无感锚点音量键监听（仅 `#if SIDELOAD_BUILD`）**：激活 `.ambient + .mixWithOthers` 音频会话（不打断背景音乐），直接锚定用户当前音量（仅当原本在 0% 静音或 100% 满音量极端边界时才微移至 12% / 88% 留出检测余量），进入时不再突然跳高音量，退出时自动还原。
- **硬件级多指防误触退出**：基于 UIKit `UIViewRepresentable` 独立追踪每个触控点初始坐标，单指点击/擦拭全吞噬；仅当 2 根手指同时静止按住 1 秒（期间任一手指位移 > 12pt 即作废）才触发退出。
- **防误触与转场安全**：使用 `.fullScreenCover` 独立呈现贴膜页，待转场落稳后激活 `.defersSystemGestures(on: .all)`、`.persistentSystemOverlays(.hidden)` 与亮度托管，切后台或退出第一时间恢复用户原亮度。

### 4. 本地开发与手动触发云端构型

- **云端构建指定变体**：在 GitHub Actions 页面点击 `Run workflow` 可手动选择构建 `sideload` 或 `appstore` 变体；每次推送默认同时校验 `AppStore` 编译通过并产出 `Sideload` 无签名 `.ipa`。
- **Mac 本地打开 Xcode 工程**：
  ```bash
  cd ios
  brew install xcodegen
  xcodegen generate
  open OCDScreenProtector.xcodeproj
  ```
