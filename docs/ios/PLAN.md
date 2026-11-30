# 随心记 iOS 版实施计划

日期：2026-11-30。状态：1.0.0 已通过模拟器验收并合并；1.1.0 补上简单 HTML 表格导入（见文末 1.1.0 补充），原计划保留为开发范围记录。

## 目标

在同一个 GitHub 仓库内新增原生 iOS 版「随心记」，保留 Android 版不动。首版范围为：

- 今天、日历、记录、专注、我的五个主模块；
- 课程表（学期、节次、课程、CSV 导入）；
- 本地提醒、应用锁、加密备份与恢复；
- 与 Android `.sxj` 备份格式双向兼容；
- 在 GitHub Actions 的 macOS 模拟器上构建、跑单元/UI 测试并输出截图；
- 验收后合并回 `main`，保留分支与 tag 以便随时回退。

多校教务网页导入（正方/强智等）放在第二阶段。1.0.0 只做 CSV 文件导入；1.1.0 已补简单表头式 HTML 表格解析，仍不做网页登录/嵌套页面/动态接口。

## 已确认的约束

- 开发机是 Windows 11，没有 macOS、Xcode 或 iPhone。iOS 编译与模拟器测试只能使用云端 macOS。
- GitHub 仓库为 public，Actions 已启用；`gh` 已获得 `workflow` 权限，可推送 `.github/workflows/ios.yml`。
- 测试验收标准为模拟器 CI + 截图，不做真机签名；如以后需要真机，再走 TestFlight 或免费 sideload。
- iOS 部署目标为 17.0。若用户的 iPhone 低于 iOS 17，再评估下调。
- iOS 单应用最多 64 条待处理本地通知，提醒采用滚动窗口，不照搬 Android 的 370 天预排。

## Git 策略

- 从 `main@d7a595a` 新建 `ios/app` 分支开发。
- 旧分支 `codex/ios-multischool` 仅作历史参考，不合并；它基于旧 main，只有占位界面。
- 每个里程碑打 annotated tag：
  - `ios-v0.1-bootstrap`：工程、CI、五 Tab 骨架；
  - `ios-v0.2-core`：模型、规则、存储、备份；
  - `ios-v0.3-parity`：五个主模块可用；
  - `ios-v0.4-timetable`：课程表与 CSV 导入；
  - `ios-v1.0.0`：验收版本；
  - `ios-v1.1.0`：简单 HTML 表格导入。
- 验收后以 merge commit 合并 `main`，保留完整 iOS 提交历史；不 force push，不改写已有提交。
- 每次提交保持可构建；CI 失败不合并。

## 工程结构

```
ios/
  project.yml                 # XcodeGen 工程定义（唯一工程源）
  Suixinji/                   # SwiftUI 应用
    App/                      # 入口、Tab 容器、AppStore、RootView
    Design/                   # 颜色、卡片、通用组件
    Features/Today|Calendar|Records|Focus|Profile|Timetable|Shared
    Platform/                 # 提醒、应用锁、图片处理
  SuixinjiCore/               # SwiftPM：模型、规则、日期、备份、CSV 解析
  SuixinjiTests/              # XCTest（应用层）
  SuixinjiUITests/            # XCUITest（导航与关键流程）
```

- 工程用 XcodeGen 生成，不把 `.xcodeproj` 作为唯一事实来源。
- 依赖：ZIPFoundation（zip）；备份加密使用系统 CryptoKit；首版未使用 GRDB/SwiftSoup。
- 首版数据存放在 Application Support 下的单个 `data.json`，由 `AppStore` 统一读写；后续数据量增长再迁移 SQLite。

## 兼容性设计

### 备份 `.sxj` v1

必须与 Android `platform/Backup.kt` 完全一致：

- 40 字节头：`SXJ1` + version 1 + iterations 600000 + 16B salt + 12B nonce；
- 头作为 AES-GCM 的 AAD；
- PBKDF2-HMAC-SHA256 派生 256-bit 密钥；
- AES/GCM/NoPadding，128-bit tag；
- 明文为 zip：`manifest.json` + `images/{uuid}.jpg`；
- manifest 为 `Snapshot(formatVersion: 1, createdAt, rows: [StoredRow])`；
- `encodeDefaults = true`，所有默认字段都会出现；解码端仍需对缺省字段做兜底。

验收方式：用 Android 生成合成 `.sxj` 测试向量，iOS 解密并恢复；iOS 导出的 `.sxj` 再由 Android/JVM 测试解密校验。

### 提醒

- `UNUserNotificationCenter`，最多 64 条待处理通知；
- 只排未来最近约 60 条，启动、回前台、数据变更后重排；
- 计时器使用本地通知 + 前台状态持久化，不依赖后台常驻。

### 网络与教务

- 1.0.0 只做 CSV；1.1.0 增加简单 HTML 表格文件导入，仍不做网页登录；
- 后续网页导入用 WKWebView + SwiftSoup，复用 Android 的 HTML 夹具与解析规则；
- ATS 只对明确需要 HTTP 的学校域名开例外，不做全局明文放行。

## 里程碑

1. **Bootstrap**（已完成）：分支、工程、CI、五 Tab 骨架、日期核心与测试；首次云端构建通过。
2. **Core**（已完成）：数据模型、规则、JSON 存储、`.sxj` 兼容、单元测试。
3. **Parity**（已完成）：五模块真实数据与交互，提醒、应用锁、备份界面、图片与深色模式。
4. **Timetable**（已完成）：学期/节次/课程表、CSV 导入；1.1.0 补简单 HTML 表格导入。
5. **Acceptance**（已完成）：UI 测试、截图、文档、合并、tag 与 GitHub 上传。

## 测试与验收

- `swift test`：日期、规则、备份、CSV 解析。
- `xcodebuild test`：模拟器单元测试 + UI 冒烟测试。
- 截图：五个 Tab 与关键流程，CI artifact 保存，人工复核。
- 备份：Android→iOS 测试向量通过；iOS→Android 双向回归未做。
- 验收门槛：CI 全绿、截图无明显布局问题、核心流程可操作、无崩溃。

## 风险

- 无本地 Xcode，SwiftUI 编译错误只能靠 CI 发现，迭代较慢；用模块化、小提交、先核心后界面缓解。
- macOS runner 可能排队，单次 5–10 分钟。
- 64 条通知上限需要产品层面的滚动排程。
- Android 备份 JSON 的字段/默认值必须逐项核对，不能只靠“看起来一样”。
- 首版只保证 CSV 与简单 HTML 表格；多校网页变体、rowspan/嵌套表格留待第二阶段，不能宣称已适配所有高校。

## 完成情况（2026-11-30）

### 1.0.0

- 验收时分支 `ios/app`，HEAD `535a820`；全绿运行 `46408444740`（Core 1m40s，App 5m0s）。
- 32 项测试：核心 21（Day 6、Rules 10、Backup 5）、应用单元 9（CSV 5、AppTab 2、图片 2）、UI 2。
- 已实现：五模块、课程表与 CSV 导入、提醒、应用锁、`.sxj` 备份、深色模式、日记图片、头像。
- 与计划的差异：
  - 数据层为 JSON，不是 SQLite；
  - 1.0.0 只有 CSV 导入，没有 HTML 文件/多校网页导入；
  - 没有课程表分享长图、农历/节假日、回收站、日程单次改期/取消的完整 UI；
  - 备份只验证 Android→iOS，未做 iOS→Android；
  - 没有真机签名与 App Store 交付。
- 验收截图：`docs/screenshots/ios-today.png`、`docs/screenshots/ios-timetable.png`；报告：`docs/ios/TEST_REPORT.md`。
- 已以 merge commit `eab3371` 合入 `main`，合并后的 CI 运行 `46413312764` 全绿；回退保留 `ios/app` 与里程碑 tag，不改写历史。

### 1.1.0

- `main` 提交 `d220d8e`；全绿运行 `46424244034`（Core 1m35s，App 6m24s）。
- 37 项测试：核心 21、应用单元 14（CSV 5、HTML 5、AppTab 2、图片 2）、UI 2。
- 新增 `HTMLCourseImport` 与 5 项单元测试；课程表“导入 HTML”支持简单表头式表格（课程/教师/教室/星期/开始节/结束节/周次）和 7 列无表头表格。
- 仍有限制：不支持多校教务嵌套页面、rowspan/合并单元格、动态接口；HTML 文件需 UTF-8。
- tag `ios-v1.1.0`；回退保留 `ios/app`、1.0.0 合并点与全部里程碑 tag。

