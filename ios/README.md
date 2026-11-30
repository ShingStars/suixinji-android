# 随心记 iOS

原生 SwiftUI 版「随心记」。当前状态：Bootstrap（工程、五 Tab 骨架、日期核心、CI）。

## 环境

- macOS + Xcode 16 或更新（仅云端 CI 需要）
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`
- iOS 17.0+

Windows 开发机不能编译 iOS；请使用 `.github/workflows/ios.yml` 的 GitHub Actions macOS runner。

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
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -derivedDataPath build \
  test
```

## 目录

- `Suixinji/`：SwiftUI 应用与五个主模块
- `SuixinjiCore/`：模型、日期、规则、备份、导入、数据库
- `SuixinjiTests/`：应用层单元测试
- `SuixinjiUITests/`：导航与关键流程 UI 测试
- `../docs/ios/PLAN.md`：范围、兼容性与里程碑

## 说明

- 模拟器构建不需要 Apple 开发者账号；真机安装需要签名。
- 课程表网页导入为第二阶段，首版只做 CSV/HTML 文件导入。
