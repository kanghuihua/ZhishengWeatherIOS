# 枳生天气 iOS（ZhishengWeatherIOS）

按开源项目 [zhishengplus/ZhishengWeather](https://github.com/zhishengplus/ZhishengWeather)
（MIT 许可证）的界面与核心功能复刻的 iOS / SwiftUI 版本，并新增日历功能。

> 上游是 Android（Kotlin / Jetpack Compose）应用。本仓库是原生 SwiftUI 移植，
> 视觉沿用上游「澄空」浅色/深色与「经典终端」两套界面、默认应用图标与信息结构。
> 台风路径、潮汐、徽章三维收藏、桌面小组件等上游专有模块未包含在本版中。

## 功能

- 天气首页：大温度、天气现象、体感、最高/最低、风、空气质量
- 天气小提示与穿搭建议（按体感、风雨雪计算）
- 逐时预报横滑卡片 + 逐时详情（温度/体感、降水概率、紫外线、风力曲线）
- 短时降水提示
- 15 日天气预报 + 温度趋势图 + 当日逐小时温度
- 天气详情：湿度、气压、紫外线、降水概率、风力、空气质量
- 日出日落与月相
- 城市管理：搜索添加、定位当前位置、排序、删除、切换
- 设置：澄空 / 经典终端、浅色 / 深色 / 跟随系统、°C / °F、模块开关
- **日历（新增）**
  - 月历（周一为一周开始，可左右滑动切月）
  - 农历日期与常见节日（春节、中秋、除夕等）
  - 每个日期格显示当日预报天气与最高温（15 日预报范围内）
  - 选中日期查看当日天气
  - 添加 / 编辑 / 删除事项，可设时间与提醒
  - 事项保存在本机，可选择同步到系统日历（EventKit）

数据来源：[Open-Meteo](https://open-meteo.com/)（无需 Key、无广告、不用登录），
与上游支持的数据源之一相同。

## 环境要求

- macOS + Xcode 16 或更高版本
- iOS 17.0 或更高版本（iPhone）

## 在 Xcode 中运行

1. 打开 `ZhishengWeather.xcodeproj`
2. 选中 `ZhishengWeather` target，在 Signing & Capabilities 中选择你的 Apple ID 团队
3. 如需改包名，修改 `PRODUCT_BUNDLE_IDENTIFIER`（默认 `com.zhisheng.weather.ios`）
4. 连接 iPhone 后按 ▶ 运行

## 生成 IPA

IPA 只能在 macOS 上用 Xcode 编译；Linux / Windows 无法直接生成。

### 方法一：本地脚本（未签名 IPA）

```bash
bash scripts/build-ipa.sh
# 产物：build/ZhishengWeather-unsigned.ipa
```

未签名 IPA 不能直接安装，需要再签名，例如：

- 用 Xcode 以你的 Apple ID 签名后安装（免费账号签名有效期 7 天）
- 用 AltStore / SideStore 等工具以自己的 Apple ID 重签名安装
- 有 Apple Developer 账号时，用开发者证书签名分发（TestFlight / Ad Hoc）

### 方法二：GitHub Actions（没有 Mac 时）

把本仓库推到 GitHub 后，打开 Actions 页，运行
**Build unsigned IPA** 工作流，完成后在 Artifacts 中下载
`ZhishengWeather-unsigned.ipa`，再按上面的方式重签名安装。

### 方法三：Xcode 归档

Xcode 菜单 Product → Archive，归档完成后在 Organizer 中
Distribute App，按你的签名方式导出 IPA。

## 许可证

本项目按 MIT 许可证发布，见 `LICENSE`（含上游版权声明）。
第三方素材与数据声明见 `THIRD_PARTY_NOTICES.md`。
天气数据 © Open-Meteo，按其条款使用。
