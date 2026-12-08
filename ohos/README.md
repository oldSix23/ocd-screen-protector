# HarmonyOS NEXT 原生端（ArkTS + ArkUI）

采用标准 HarmonyOS NEXT Stage 模型（`compatibleSdkVersion: 5.0.0(12)`），零三方依赖：

- **`EntryAbility.ets`**：全屏沉浸式窗口、退后台自动恢复系统亮度与常亮；
- **`ScreenGeometry.ets`**：通过 `@kit.ArkUI` 的 `display.getCutoutInfo()` 获取挖孔区域，按真实 PPI 动态换算毫米；
- **`SensorsManager.ets`**：基于 `@kit.SensorServiceKit` 实现低通滤波十字水平仪 + Z 轴高通滤波「轻敲桌面两下」显隐线条；
- **`Index.ets`**：首页所见即所得实时预览 + 贴膜全屏防误触（双指静止长按 1 秒退出）+ 贴后验收（挡屏标尺 / 纯白照气泡 / 纯黑查灰）。

### 本地打开构建
使用 **Huawei DevEco Studio 5.0+** 直接打开 `ohos/` 目录，配置签名后即可一键真机运行或编译 `.hap`。
