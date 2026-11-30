# 随心记 iOS 1.1.0 测试报告

日期：2026-11-30（Asia/Shanghai）。验收对象：`main` 分支，SwiftUI 版「随心记」，iOS 17.0+。1.1.0 在 1.0.0 基础上增加简单 HTML 表格导入。

## 结论

首版 iOS 应用已在 GitHub Actions 的 macOS 模拟器上完成构建、单元测试与 UI 流程测试。1.0.0 的最初全绿运行是 [46408444740](https://github.com/ShingStars/suixinji-android/actions/runs/46408444740)，合并到 `main` 后的运行 [46413312764](https://github.com/ShingStars/suixinji-android/actions/runs/46413312764) 同样全绿；1.1.0 的最新全绿运行是 [46424244034](https://github.com/ShingStars/suixinji-android/actions/runs/46424244034)。

- 37 项测试全部通过：核心包 21 项、应用单元 14 项、UI 2 项。
- App job 6 分 24 秒；Core job 1 分 35 秒。
- 产物包含 `.xcresult`、构建日志与两张截图，可在该次 Actions 运行的 Artifacts 下载。
- 另生成未签名 arm64 IPA（1.1.0，SHA-256 `81be7d3f…4ff124`），供 Sideloadly/AltStore 自签安装；它不是签名验收，也未上架 App Store。安装说明见 [`SIDELOAD.md`](SIDELOAD.md)。

## 环境

| 项目 | 实际环境 |
|---|---|
| 开发机 | Windows 11，无 macOS、Xcode、iPhone |
| 云端 | GitHub Actions `macos-15` |
| Xcode | 16.4（`Xcode_16.4.app`） |
| iOS SDK | iPhoneSimulator 18.5 |
| 模拟器 | iPhone 16（iOS 18.5） |
| 工程生成 | XcodeGen |
| 依赖 | ZIPFoundation 0.9.21 |

## 测试结果

| 范围 | 数量 | 结果 | 耗时 |
|---|---:|---|---:|
| 核心 `SuixinjiCore` | 21 | 全部通过 | 约 50 秒 |
| 应用单元 `SuixinjiTests` | 14 | 全部通过 | 约 12.5 秒 |
| UI `SuixinjiUITests` | 2 | 全部通过 | 约 103 秒 |
| 合计 | 37 | 0 失败、0 跳过 | App job 6 分 24 秒 |

核心包明细：

- `DayTests` 6 项：ISO 解析、星期、跨月/跨年、周一起始、月网格 35/42 格、Codable。
- `RulesTests` 10 项：重复日程、教学周、单双周/指定周课程、单次改期与完成快照、打卡周目标/连续记录/补卡、计时暂停、Android `repeat` JSON 键兼容。
- `BackupTests` 5 项：加密备份往返、错误密码、篡改拒绝、短密码拒绝、读取 Android 生成的 `.sxj` 固定向量。

应用单元明细：

- `AppTabTests` 2 项：五个 Tab 的标题与图标。
- `CourseCSVTests` 5 项：表头/引号周次、无表头、全周、非法星期、节次越界。
- `HTMLCourseImportTests` 5 项：表头+实体+周次、7 列无表头、缺星期表头拒绝、无表格拒绝、节次越界拒绝。
- `AppStoreImageTests` 2 项：图片缩放写入并经备份恢复保留附件、非法数据拒绝。

UI 明细：

- `AppShellUITests.testAllTabsOpen`：启动后依次打开五个 Tab，断言标题。
- `ContentFlowUITests.testCreateEventDiaryHabitAndCourse`：从空数据创建日程、日记、习惯、学期和课程，最后打开课程表并断言课程与教室；截图附在 xcresult。

## 截图证据

- `docs/screenshots/ios-today.png`：iPhone 16 上的“今天”页，iOS 18.5 模拟器，真实数据为空态。
- `docs/screenshots/ios-timetable.png`：内容流程结束时的课程表，显示新建课程 `UI Course / A101`，七列在首屏可见。

截图来自上述全绿运行的 xcresult attachments；不是设计稿或手工拼图。

## 已实现范围

- 今天、日历、记录、专注、我的五个主模块，真实数据读写。
- 日程新增/编辑/完成，重复规则，单次完成快照。
- 图文日记，照片导入（最长边 2400、JPEG 0.9），习惯打卡与周目标/连续天数。
- 番茄钟开始/暂停/继续/完成/放弃，今日与本周统计。
- 学期、节次、课程表与 CSV/HTML 导入（表头/无表头、引号、周次范围、单双周；HTML 仅简单表头式表格）。
- 本地提醒滚动排程（日程/课程/习惯，iOS 64 条上限内）。
- 应用锁（LocalAuthentication，冷启动/进后台锁定）。
- `.sxj` 加密备份导出、恢复、密码校验与恢复前安全副本；兼容读取 Android 生成的备份。
- 深色模式、头像、个人资料编辑。

## 已知限制

- 课程导入支持 CSV 与简单表头式 HTML 表格；多校教务网页登录、rowspan/嵌套表格、动态接口尚未实现。
- 未接入农历、法定节假日/调休标记、课程表分享长图、回收站、日程单次改期/取消的完整 UI。
- 数据层使用单个 JSON 文件，不是 SQLite；数据量很大时的性能尚未评估。
- 提醒点击、生物识别、文件选择器位置、后台锁屏行为只在模拟器编译/自动化层面验证，没有真机证据。
- 未签名 IPA 不能直接双击安装；真机需要 Sideloadly/AltStore 自签，或使用 Apple 开发者账号/TestFlight。免费 Apple ID 的签名 7 天过期。
- 备份兼容为单向验证：Android 生成 `.sxj` 可由 iOS 恢复；iOS 导出的 `.sxj` 尚未在 Android 上做恢复回归。
- 窄屏 iPhone（如 SE）上七列课程表需要横向滚动；iPhone 16 上首屏可见。

## 回退方式

- 分支：`ios/app` 保留完整开发历史；1.0.0 以 merge commit `eab3371` 合入 `main`，1.1.0 直接提交到 `main`；不 force push。
- 里程碑 tag：`ios-v0.1-bootstrap`、`ios-v0.2-core`、`ios-v0.3-parity`、`ios-v0.4-timetable`、`ios-v1.0.0`、`ios-v1.1.0`。
- 任一次 CI 的 `ios-test-results` artifact 保留当次日志、`.xcresult` 与截图。
