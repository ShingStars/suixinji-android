# iOS 未签名 IPA 安装说明（Sideloadly / AltStore）

这是「随心记」iOS 1.1.0 的**未签名** IPA，供 Windows + iPhone 使用免费 Apple ID 自签安装。
它不是 App Store 版本，也没有经过 Apple 公证；安装后需要每 7 天重新签名（免费 Apple ID 的限制）。

- 下载：[GitHub Release `ios-v1.1.0-unsigned`](https://github.com/ShingStars/suixinji-android/releases/tag/ios-v1.1.0-unsigned)
- 文件：`Suixinji-unsigned.ipa`
- SHA-256：`81be7d3f2a8ced491843bee0bc382118982a566db4f5d1c71a9e16a4494ff124`
- 构建：GitHub Actions [run 46464053324](https://github.com/ShingStars/suixinji-android/actions/runs/46464053324)
- 要求：iPhone 运行 iOS 17.0 或更高；Windows 10/11；USB 数据线；Apple ID（免费账号即可）

## 安装步骤

1. 在 Windows 上安装 [Sideloadly](https://sideloadly.io/)，以及微软商店的 **Apple Devices**（或 iTunes），确保 iPhone 能被电脑识别。
2. 用数据线连接 iPhone，解锁并点“信任此电脑”。
3. iPhone 打开 **设置 → 隐私与安全性 → 开发者模式**，开启后按提示重启。（iOS 16 及以上必须开启。）
4. 打开 Sideloadly，把 `Suixinji-unsigned.ipa` 拖入窗口；Bundle ID 保持 `cn.suixinji.ios` 即可。
5. 输入自己的 Apple ID；按提示完成双重认证。Sideloadly 会向 Apple 申请免费开发证书并签名安装。
6. 安装完成后，iPhone 打开 **设置 → 通用 → VPN 与设备管理**，信任对应的开发者描述文件。
7. 回到桌面打开「随心记」。首次使用面容 ID 前，请先给 iPhone 设置锁屏密码。

## 免费 Apple ID 的限制

- 签名 **7 天**后过期，App 会无法打开；需要重新用 Sideloadly 覆盖安装。App 数据通常会保留，但重装前建议在 App 内导出 `.sxj` 备份。
- 免费账号同时最多签名 3 个自签 App。
- 没有推送通知、iCloud、后台任务等需要付费开发者账号的能力；**本地通知**不受影响。
- 不能通过 App Store 更新；新版本需重新下载 IPA 并覆盖签名。

## 常见问题

**Sideloadly 找不到设备**：先装 Apple Devices/iTunes，换 USB 口或数据线，解锁手机后重试。

**安装时报 `Unable to install` / 证书错误**：退出 Sideloadly，确认 Apple ID 能正常登录；免费证书名额可能已满，撤销旧证书后重试。

**打开提示“未受信任的开发者”**：到“设置 → 通用 → VPN 与设备管理”信任描述文件。

**面容 ID 不可用**：确认设备设置了锁屏密码；模拟器不支持面容 ID。

## 这是否算“测试通过”？

不是真机签名测试。1.1.0 已在 GitHub Actions 的 macOS 模拟器上通过 37 项自动化测试；本 IPA 只验证了设备架构（arm64）、包结构、Info.plist、未签名状态和 SHA-256。真机安装、通知、面容 ID、文件选择器仍需你按上面步骤验收。
