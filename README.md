<div align="center">
  <img src="assets/icon/opentime_icon.png" width="108" alt="OpenTime 图标" />
  <h1>OpenTime</h1>
  <p><strong>黑白双时，精确到秒。</strong></p>
  <p>一款使用 Flutter 开发的 UTC / 世界时区时钟与日历，支持 Windows 与 Android。</p>
  <p>
    <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50.3-02569B?logo=flutter&logoColor=white" />
    <img alt="Dart" src="https://img.shields.io/badge/Dart-3.14.3-0175C2?logo=dart&logoColor=white" />
    <img alt="Tests" src="https://img.shields.io/badge/tests-46%20passed-2E7D32" />
    <img alt="License" src="https://img.shields.io/badge/license-GPL--3.0-black" />
    <a href="https://github.com/wugeng20/OpenTime/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/wugeng20/OpenTime?sort=semver&logo=github" /></a>
  </p>
  <p>
    <a href="#下载安装">下载</a> ·
    <a href="#界面预览">界面</a> ·
    <a href="#功能">功能</a> ·
    <a href="#开发">开发</a> ·
    <a href="#许可证">许可证</a>
  </p>
</div>

---

OpenTime 采用 **C · 双时 DUAL** 设计：本地时间与 UTC+0 并排显示到秒，点按卡片打开覆盖整个 App 的详情页；世界时区提供 24 小时昼夜条、城市搜索 / 星标与 38 个固定偏移标准时间；内置带农历、节气、节假日、调休与宜忌的月历。

> 切换 UTC+0 只会切换 OpenTime 的主时钟，**不会修改系统时间**。

> 📦 **下载：** [GitHub Releases · v1.4.4](https://github.com/wugeng20/OpenTime/releases/tag/v1.4.4)。仓库只保留源码、资源与文档，不提交 `dist/` 构建产物。

## 1.4.4 更新

- **文案减法**：移除时钟、城市和标准时间详情里的解释性注释，以及「点按卡片打开详情」等重复操作提示；保留状态、数据来源和操作所必需的说明。
- **项目整理**：移除概念稿、临时构建目录、缓存、IDE 文件，以及旧版交付物和未引用截图。截图库精简为 16 张，仓库当前版本约 **18.9 MB**；`dist/` 已从 Git 索引移除并加入 `.gitignore`。
- **Releases 发布**：Windows x64 与 Android（arm64-v8a / armeabi-v7a / x86_64）已重新构建，版本 **1.4.4+10**，编译产物统一由 [GitHub Releases](https://github.com/wugeng20/OpenTime/releases/tag/v1.4.4) 托管。

## 下载安装

### Windows x64

[下载 OpenTime-Windows-x64-v1.4.4.zip](https://github.com/wugeng20/OpenTime/releases/download/v1.4.4/OpenTime-Windows-x64-v1.4.4.zip) · 23,758,941 字节 · 18 个文件

完整解压后双击 `OpenTime.exe`。需要 Windows 10/11 x64；请保持目录完整，不要只移动 exe。构建没有代码签名，首次运行可能看到 SmartScreen 提示。

### Android

| 架构 | 下载 | 大小 | 适用 |
| --- | --- | ---: | --- |
| **arm64-v8a** | [OpenTime-Android-v1.4.4-arm64-v8a.apk](https://github.com/wugeng20/OpenTime/releases/download/v1.4.4/OpenTime-Android-v1.4.4-arm64-v8a.apk) | 31.4 MB | 大多数现代手机 |
| armeabi-v7a | [OpenTime-Android-v1.4.4-armeabi-v7a.apk](https://github.com/wugeng20/OpenTime/releases/download/v1.4.4/OpenTime-Android-v1.4.4-armeabi-v7a.apk) | 28.7 MB | 较旧的 32 位 ARM 设备 |
| x86_64 | [OpenTime-Android-v1.4.4-x86_64.apk](https://github.com/wugeng20/OpenTime/releases/download/v1.4.4/OpenTime-Android-v1.4.4-x86_64.apk) | 32.6 MB | x86_64 模拟器 / 设备 |

- Android 7.0+，minSdk 24 / targetSdk 36，包名 `dev.opentime.opentime`。
- 三份 APK 均为 `versionName=1.4.4`，`versionCode` 依次为 2010 / 1010 / 4010。
- 使用 Android Debug 证书签名（APK Signature Scheme v2 校验通过），适合直接安装体验，不用于应用商店发布。
- 首次使用天气时可按需授权定位；拒绝权限会回退到 IP 近似定位。

SHA-256：

```text
37FB0F53C5FB0B41214EA65165ADD3CFA49FF3BAEF2C53AE34093C493664DC4E  OpenTime-Android-v1.4.4-arm64-v8a.apk
7979519F30C574850C972235C7987F42BD2F634DC21F015191D760CBDB362153  OpenTime-Android-v1.4.4-armeabi-v7a.apk
5EC276FD11A0085FFEF5C1909CBDDFA4D317191577B1FF57C9B804DF791261D0  OpenTime-Android-v1.4.4-x86_64.apk
6C726444D065AE1D06C9D175CDC1730C7A205CF9D4A6A60C6F4B5A7F8462B11A  OpenTime-Windows-x64-v1.4.4.zip
```

## 界面预览

> 以下为 Flutter Widget 树加载真实 MiSans 字体的固定时间渲染，用于稳定展示界面。

| 时间（手机） | 深色 · 时间 | 时钟详情 · App 内全屏 | 世界时区 · 已选 |
| --- | --- | --- | --- |
| ![时间](screenshots/app-home-mobile.png) | ![深色时间](screenshots/app-home-dark-mobile.png) | ![时钟详情](screenshots/app-clock-detail-mobile.png) | ![世界时区](screenshots/app-world-mobile.png) |

| 标准时间 · 38 个固定偏移 | 标准时间详情 | 城市时区详情 |
| --- | --- | --- |
| ![标准时间](screenshots/app-world-standards-mobile.png) | ![标准时间详情](screenshots/app-standard-detail-mobile.png) | ![城市详情](screenshots/app-city-detail-mobile.png) |

| 日历（手机） | 2027 年 1 月 · 休 / 班标记 | 日历（宽屏） |
| --- | --- | --- |
| ![日历](screenshots/app-calendar-mobile.png) | ![2027年1月](screenshots/app-calendar-january-mobile.png) | ![日历宽屏](screenshots/app-calendar-desktop.png) |

| 宽屏 · 时间 | 宽屏 · 标准时间 | 宽屏 · 时钟详情 | 常亮全屏 · 控件隐藏 |
| --- | --- | --- | --- |
| ![宽屏时间](screenshots/app-home-desktop.png) | ![宽屏标准时间](screenshots/app-world-standards-desktop.png) | ![宽屏时钟详情](screenshots/app-clock-detail-desktop.png) | ![全屏时钟](screenshots/app-fullscreen-idle-desktop.png) |

| 设置（手机） | 设置 · 自定义 NTP 与下方分组 |
| --- | --- |
| ![设置](screenshots/app-settings-mobile.png) | ![设置下半部](screenshots/app-settings-form-mobile.png) |

## 功能

### 首页 · 双时主时钟

- 本地时间与 UTC+0 并排，大号「时 / 分」配独立秒盘，**精确到秒**。
- 点按任一时钟卡片进入 App 内全屏详情：实时大时钟、标准时间、IANA 时区、日期与夏令时说明。右上角有关闭按钮（桌面也可按 Esc）。
- 非主时钟在详情内提供「设为主时钟」按钮；切换只影响 OpenTime，不改系统时间。

### 世界时区与标准时间

- 内置 **56 个常用城市**（IANA 时区，自动处理夏令时）；支持中文、英文、国家与时差搜索。
- `已选 / 全部时区 / 标准时间 / 工作时段` 四个视图；星标管理首页展示城市。
- **24 小时昼夜条**：基于城市经纬度估算日出日落，标明白昼、夜间、极昼 / 极夜与工作状态。
- **38 个固定偏移标准**：覆盖 UTC−12 到 UTC+14，包含整小时与常用 30 / 45 分钟偏移，不参与夏令时切换。
- 标准时间列表标题只保留「偏移 + 名称」，如 `UTC−12 国际日期变更线西部时间`；缩写 `AoE` 显示在左侧徽章中。支持 `CST`、`UTC+8`、英文名和代表地区搜索。
- 所有城市卡和标准时间卡均可点击打开 App 内全屏详情，秒盘与相对时差实时更新。

### 日历

- 周一起始的六周月历，每格同时显示公历数字、农历日 / 月首、节气或节日。
- 官方休假 / 调休以红色「休」与蓝色「班」标记；「本月一览」汇总当月节气、节日与休假区间。
- 点选日期查看农历、年 / 月 / 日干支、节气 / 节日与宜忌。
- 支持月份横条、上月 / 下月、回到今天；宽屏为左右分栏，深色模式完整适配。

### 网络校时

- 顺序：**自定义 NTP → 内置 NTP → HTTPS 回退**。
- 内置 NTP：`ntp.aliyun.com` → `time.cloudflare.com` → `time.apple.com`。
- HTTPS 回退：Cloudflare trace / timeapi.io。
- 可在设置中自定义 `host` 或 `host:port`，自动规范化、校验与去重；支持启动自动校准与手动校准。
- 只调整 OpenTime 的显示，不写系统时间；离线时退回本机时钟继续走时。

### 常亮全屏

- 纯黑背景 + 白色大数字，显示主时钟、副时区、日期、农历、天气、下一节日与校准状态。
- 约 4 秒无操作自动隐藏控件，点按恢复，Esc / 退出按钮返回。
- Windows 使用无边框全屏；Android 使用 `immersiveSticky` + `wakelock_plus` 保持常亮。

### 外观与天气

- 浅色 / 深色 / 跟随系统，默认浅色，并持久化选择；Windows 标题栏同步明暗。
- 设备定位优先，不可用时回退 IP 近似定位；天气来自 Open-Meteo，标注「设备定位 / IP 近似」。
- 天气缓存 30 分钟；首次失败后 3 秒自动重试一次，也可点按天气卡手动重试；天气 / 定位失败不影响时钟。
- 底部悬浮胶囊导航、3 px 细滚动条、原创 OT 图标。

## 验证与质量

| 项目 | 结果 |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | **46 / 46 通过**（calendar 6 + core 19 + widget 21） |
| Windows 构建 | `flutter build windows --release` 成功，exe 版本 1.4.4+10 |
| Windows 烟测 | zip 解压到干净临时目录后启动成功，NTP / 定位 / 天气 / 双时时钟正常 |
| Android 构建 | `--split-per-abi` 产出三份 APK，版本 1.4.4，`apksigner verify` 通过（v2） |
| GitHub Release | [v1.4.4](https://github.com/wugeng20/OpenTime/releases/tag/v1.4.4) 四个附件；大小与 SHA-256 已和 Release 附件校验值核对一致 |

自动化测试覆盖 NTP / HTTPS 回退、天气与定位、主题切换、底部胶囊的命中区域、日历与调休、全屏自动隐藏、App 内全屏详情秒针、应用生命周期暂停 / 恢复、360×800 窄屏、标准时间搜索与详情刷新等。

**真机与性能参考**：1.4.3 曾在一台 arm64-v8a Android 17 真机上通过无线 ADB 验证，包括冷启动、首页双时、详情秒针、世界时区 / 标准时间、全屏详情和前后台调度；1.4.4 重新构建并完成 Windows 实机烟测，未再次覆盖手机安装。1.4.3 同机单次观测：首页稳定后 PSS 约 197 MB（1.4.2 基线 295 MB），按 HOME 后 8 秒 CPU 时间增量为 0，回到前台后 PSS 约 125 MB。数值用于比较优化前后，并非严格基准测试。

## 开发

环境：**Flutter 3.50.3 / Dart 3.14.3**；界面基于 `material_ui`，桌面窗口使用 `window_manager 0.7.2`，定位使用 `geolocator 14.0.1`。Android 构建使用 JDK 21、Android SDK Platform 36、Build-Tools 36.0.0、NDK 28.2.13676358。

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d windows

flutter build windows --release
flutter build apk --release --split-per-abi
```

- 首次构建 Android 前请先配置 JDK 21 与 Android SDK（`flutter config --jdk-dir` / `--android-sdk`）。
- `android/gradle.properties` 保留了 `kotlin.incremental=false`，避免 Windows 跨盘 Pub 缓存的 Kotlin 2.4.20 增量缓存问题，不影响应用行为。
- Gradle wrapper / Maven 仓库配置了腾讯云与阿里云镜像以加速下载。
- 源码约 0.7 MB（不含交付产物与截图）；`build/`、`.dart_tool/`、`dist/` 等均为可重新生成的本地构建产物，不提交到仓库。

## 项目结构

```text
lib/
  main.dart
  core/        app_controller · location_service · cities · city_display
               time_sync · weather_service · solar · time_standards
               calendar_info · calendar_data · formatting · models · platform_bridge
  ui/          shell · home_page · world_page · calendar_page · seconds_dial
               settings_page · detail_overlay · fullscreen_page · day_rail
               style · widgets · actions
assets/
  fonts/       MiSans-Regular.ttf (400) · MiSans-Demibold.ttf (600)
  icon/        opentime_icon.png
android/       Android 工程、启动图标与 Gradle 配置
windows/       Windows 原生 Runner 工程
test/          core_test.dart · calendar_test.dart · widget_test.dart（46 项）
screenshots/   16 张精选 Widget 渲染图
```

发布附件不占仓库空间：从 [GitHub Releases](https://github.com/wugeng20/OpenTime/releases/tag/v1.4.4) 下载 Windows zip 与三份 Android APK。本地构建后生成的 `dist/` 已在 `.gitignore` 中忽略。

## 隐私与资源说明

- OpenTime 没有自有服务器、账号、广告或统计 SDK；偏好、校时历史、天气快照仅保存在本机。
- 请求天气时，设备定位坐标或 IP 近似位置会发送给 Open-Meteo；设备定位权限由系统控制。
- 时区数据来自 IANA 时区数据库（`timezone` 包），农历 / 节气 / 节日数据来自 `lunar` 包，天气来自 Open-Meteo。
- 字体为小米 **MiSans**（[官方下载](https://hyperos.mi.com/font-download/MiSans.zip)），保留 Regular 与 Demibold 两档；应用图标为原创 OT 单色图标，源图位于 `assets/icon/`。
- README 截图均使用固定的示例时间与地点，不包含个人设备、地理位置或账号信息。

## 许可证

本项目以 **GNU General Public License v3.0** 发布，完整条款见 [LICENSE](LICENSE)。
