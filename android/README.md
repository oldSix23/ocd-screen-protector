# Android 原生端（M2 规划）

技术栈：**Kotlin + Jetpack Compose**

核心对齐能力：
- 使用 `Display.getRoundedCorner()` 与 `DisplayCutout.getCutoutPath()` 动态绘制屏幕真实 R 角与挖孔轮廓；
- `onKeyDown` 前台拦截任意音量键，秒切「对位轮廓 / 100% 纯黑清灰」，1.2 秒内连按 3 次退出；
- 沉浸式全屏防误触（默认）+ 可选 `startLockTask()` 屏幕固定（异常静默降级，退出自动 `stopLockTask()`）。
