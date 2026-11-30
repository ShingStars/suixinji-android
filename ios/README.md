# 随心记 iOS

原生 SwiftUI 版「随心记」，iOS 17.0+。当前版本 **1.1.0**，同时提供模拟器验收版和未签名 IPA。

## 状态

- 已在 GitHub Actions `macos-15` + Xcode 16.4 + iPhone 16（iOS 18.5 模拟器）上构建并通过 37 项测试：核心 21、应用单元 14、UI 2。
- 最近一次全绿运行：[actions/runs/46424244034](https://github.com/ShingStars/suixinji-android/actions/runs/46424244034)。
- 未签名 IPA 已通过独立工作流生成，可用 Sideloadly/AltStore + 免费 Apple ID 自签安装；没有签名版，未上架 App Store，未做真机验收。安装步骤见 [`docs/ios/SIDELOAD.md`](../docs/ios/SIDELOAD.md)。
- 详细结果与已知限制见 [`docs/ios/TEST_REPORT.md`](../docs/ios/TEST_REPORT.md)。

## 已实现

- 今天、日历、记录、专注、我的五个主模块，本地 JSON 存储。
- 日程新增/编辑/完成、重复规则、教学周与课程表（CSV、简单 HTML 表格导入）。
- 图文日记、照片导入、习惯打卡、番茄钟统计。
- 本地提醒滚动排程（日程/课程/习惯）、应用锁、深色模式、头像。
- `.sxj` 加密备份导出与恢复，兼容读取 Android 生成的备份。

## 首版限制

- 课程表支持 CSV 与简单表头式 HTML 表格；多校教务网页登录/嵌套页面解析在第二阶段。
- 未接入农历/节假日、回收站、日程单次改期/取消的完整 UI、课程表分享长图。
- 数据层是单个 JSON 文件，尚未迁移到 SQLite；大数据量性能待评估。
- 提醒、生物识别、文件选择器、后台锁屏没有真机验收；备份只验证了 Android→iOS 读取，iOS→Android 恢复回归未做。

## 环境

- macOS + Xcode 16 或更新（仅云端 CI 需要）
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`
- 模拟器：iPhone 16 / iOS 18.5（CI 自动选择）

Windows 开发机不能编译 iOS；请使用 `.github/workflows/ios.yml`。

## 生成与构建

```bash
cd ios
xcodegen generate
open Suixinji.xcodeproj
```

命令行构建：

```bash
xcodebuild \
  -project Suixinji.xcodeproj \
  -scheme Suixinji \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## 测试

核心包（macOS 上可独立跑）：

```bash
cd ios/SuixinjiCore
swift test
```

应用与 UI 测试：

```bash
cd ios
xcodegen generate
xcodebuild \
  -project Suixinji.xcodeproj \
  -scheme Suixinji \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build \
  test
```

## 目录

- `Suixinji/`：SwiftUI 应用与五个主模块
- `SuixinjiCore/`：模型、日期、规则、备份、CSV/HTML 解析
- `SuixinjiTests/`：应用层单元测试
- `SuixinjiUITests/`：导航与内容创建流程测试
- `../docs/ios/PLAN.md`：范围、兼容性与里程碑
- `../docs/ios/TEST_REPORT.md`：测试结果、截图与限制

## 回退

- 开发历史保留在 `ios/app` 分支；验收后以 merge commit 合入 `main`，不 force push。
- tag：`ios-v0.1-bootstrap`、`ios-v0.2-core`、`ios-v0.3-parity`、`ios-v0.4-timetable`、`ios-v1.0.0`、`ios-v1.1.0`。
