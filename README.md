# 强迫症贴膜 (OCD Screen Protector)

> 极简、零配置开箱即用的跨端原生贴膜辅助工具 —— 把「AA 区物理像素对位轮廓 + OLED 纯黑查灰 + 十字水平仪 + 屏内防误触 + 贴后挡屏标尺与照气泡」收拢进一个不到 1MB 的原生小工具里。

## 当前进度（Monorepo）

- **`ios/`（M1 已完成）**：纯 SwiftUI 原生实现（支持 **iOS 16.0+**，兼容巨魔 TrollStore / AltStore / SideStore / Sideloadly 侧载），零第三方依赖，包含 `Sideload` 与 `AppStore` 双编译变体隔离。
- **`android/`（M2 规划）**：Kotlin + Jetpack Compose 原生实现。
- **`ohos/`（M3 规划）**：HarmonyOS NEXT ArkTS 原生实现。

---

## 核心体验设计

1. **所见即所得，默认即最优**  
   打开首页背景即为真实全屏对位轮廓图，调整线色（纯白 / 荧光绿 / 红）、线宽（`1px / 2px / 3px`）与十字水平仪开关时实时预览；点击 **「进入贴膜模式」** 无缝保留轮廓、自动拉高亮度并锁定屏内触控。
2. **一屏直达清灰 + 对位，零触碰显隐纯黑**  
   - 对位轮廓页 99% 面积本身即 OLED 纯黑，绝大多数场景一屏即可直接清灰并落膜；
   - **侧载版**：按**任意音量键（+ / -）**一键隐去线条变 100% 纯黑查边角微尘（退出自动还原原音量）；1.2 秒内连按 3 次音量键或**双指静止长按屏幕 1 秒**退出；
   - **上架版（`AppStore` 构型）**：编译期彻底剔除音量键与私有 API 代码，默认采用零权限的**轻敲桌面两下**显隐轮廓。
3. **能力驱动裁剪**  
   当前设备或分发渠道不支持的能力自动隐藏，绝不向用户展示无效开关。
4. **贴后独立验收页**  
   贴完膜后可自由切换 **「1/2/4/6/8px 挡屏标尺（带本机真实 PPI 毫米换算）」** 与 **「最高亮度纯白照气泡」**。

---

## 如何在 Windows 上获取 iOS 侧载 `.ipa`（无需 Mac）

本仓库内置了 `.github/workflows/ios-sideload-ipa.yml`，利用 GitHub Actions 免费的 macOS Runner 自动编译未签名 `.ipa`：

1. 在 GitHub 创建一个新仓库（公开或私有均可），将本项目推送到 `main` 分支：
   ```bash
   git remote add origin https://github.com/<你的用户名>/ocd-screen-protector.git
   git push -u origin main
   ```
2. 打开仓库的 **Actions** 页面，等待 `Build iOS Unsigned IPA` 运行完成（约 1~2 分钟）。
3. 在运行结果底部的 **Artifacts** 中下载 `OCDScreenProtector-sideload-ipa`，解压得到 `OCDScreenProtector-sideload-unsigned.ipa`。
4. 安装到 iPhone：
   - **TrollStore（iOS 16.0–16.6.1 / 17.0 巨魔用户）**：直接空投/导入 `.ipa` 永久免签安装；
   - **AltStore / SideStore / Sideloadly（任意 iOS 16+ 机型）**：用免费 Apple ID 签名侧载安装。

## 在 Mac 本地打开开发

```bash
cd ios
brew install xcodegen
xcodegen generate
open OCDScreenProtector.xcodeproj
```
