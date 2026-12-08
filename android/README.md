# Android 原生端（Kotlin + Jetpack Compose）

纯原生实现（`minSdk 26` / `targetSdk 35`），开启 R8 代码与资源压缩，APK 极简轻量：

- **`DisplayGeometry.kt`**：Android 12+ 直读 `WindowInsets.getRoundedCorner()` 四角精确圆角 + `DisplayCutout.getCutoutPath()` 真实挖孔/药丸/水滴描边路径；
- **`MainActivity.kt`**：前台 `onKeyDown` 原生拦截任意音量键（**不改系统音量、不弹音量条**），短按秒切纯黑/轮廓，1.2 秒连按 3 次退出；支持高级可选 `startLockTask()` 屏幕固定并退出自动解固定；
- **`TwoFingerHoldExitOverlay.kt`**：全屏吞噬单指擦拭，双指静止长按 1 秒安全退出；
- **`InspectModeScreen.kt`**：贴后验收三合一（1/2/4/6/8px 挡屏标尺 + 纯白照气泡 + 纯黑查灰）。

### 云端与本地构建
- GitHub Actions `Build Android APK` 自动构建 R8 精简版可安装 `.apk`；
- 本地安装 Android Studio / Gradle 8.9+ 后，在 `android/` 目录执行 `gradle assembleRelease` 即可出包。
