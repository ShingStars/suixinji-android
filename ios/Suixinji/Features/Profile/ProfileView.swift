import SwiftUI

struct ProfileView: View {
    var body: some View {
        ScreenScaffold(
            eyebrow: "生活的记录者",
            title: "我的",
            tab: .profile
        ) {
            ProfileCard()

            VStack(spacing: 0) {
                ProfileRow(icon: "paintpalette", title: "外观", value: "跟随系统")
                Divider().overlay(Theme.line)
                ProfileRow(icon: "externaldrive", title: "备份与恢复", value: "未备份")
                Divider().overlay(Theme.line)
                ProfileRow(icon: "lock.shield", title: "应用锁", value: "未开启")
                Divider().overlay(Theme.line)
                ProfileRow(icon: "info.circle", title: "关于随心记", value: "0.1.0")
            }
            .cardStyle(padding: 0)

            Text("本地优先 · 无账号 · 无广告")
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
    }
}

private struct ProfileCard: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.fill")
                .font(.system(size: 28))
                .foregroundStyle(Theme.sageDark)
                .frame(width: 62, height: 62)
                .background(Theme.sageSoft, in: Circle())

            VStack(alignment: .leading, spacing: 5) {
                Text("生活的记录者")
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Text("给生活一点留白")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondary)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }
}

private struct ProfileRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.sage)
                .frame(width: 24)
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.ink)
            Spacer()
            Text(value)
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondary)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.secondary.opacity(0.6))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
    }
}
