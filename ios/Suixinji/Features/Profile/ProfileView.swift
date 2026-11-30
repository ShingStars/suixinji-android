import SwiftUI
import PhotosUI
import UIKit
import UserNotifications
import SuixinjiCore

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore

    @State private var showProfileEditor = false
    @State private var showTimetable = false
    @State private var showFocusSettings = false
    @State private var showBackup = false
    @State private var message: String?
    @State private var notificationStatus = "检查中"
    @AppStorage("ios.appLock") private var appLockEnabled = false

    private var settings: Settings { store.data.settings }

    var body: some View {
        ScreenScaffold(
            eyebrow: "生活的记录者",
            title: "我的",
            tab: .profile
        ) {
            Button {
                showProfileEditor = true
            } label: {
                ProfileCard(
                    settings: settings,
                    avatarData: store.imageData(for: settings.avatar ?? "")
                )
            }
            .buttonStyle(.plain)

            VStack(spacing: 0) {
                Button {
                    showTimetable = true
                } label: {
                    ProfileRow(
                        icon: "graduationcap",
                        title: "课程表",
                        value: "\(store.data.terms.count) 个学期"
                    )
                }
                .buttonStyle(.plain)

                Divider().overlay(Theme.line)

                Button {
                    showFocusSettings = true
                } label: {
                    ProfileRow(
                        icon: "hourglass",
                        title: "专注设置",
                        value: "\(settings.focusMinutes) 分钟"
                    )
                }
                .buttonStyle(.plain)

                Divider().overlay(Theme.line)

                Menu {
                    Picker("外观", selection: themeBinding) {
                        Text("跟随系统").tag("system")
                        Text("浅色").tag("light")
                        Text("深色").tag("dark")
                    }
                } label: {
                    ProfileRow(icon: "paintpalette", title: "外观", value: themeName)
                }

                Divider().overlay(Theme.line)

                VStack(spacing: 0) {
                    NotificationRow(
                        icon: "bell",
                        title: "日程提醒",
                        isOn: binding(\.eventNotifications)
                    )
                    Divider().overlay(Theme.line).padding(.leading, 54)
                    NotificationRow(
                        icon: "graduationcap",
                        title: "课程提醒",
                        isOn: binding(\.courseNotifications)
                    )
                    Divider().overlay(Theme.line).padding(.leading, 54)
                    NotificationRow(
                        icon: "checkmark.seal",
                        title: "习惯提醒",
                        isOn: binding(\.habitNotifications)
                    )
                    Divider().overlay(Theme.line).padding(.leading, 54)
                    NotificationRow(
                        icon: "hourglass",
                        title: "专注提醒",
                        isOn: binding(\.focusNotifications)
                    )
                }

                Divider().overlay(Theme.line)

                Button {
                    Task {
                        let granted = await NotificationScheduler.requestAuthorization()
                        if granted {
                            notificationStatus = "已开启"
                            NotificationScheduler.reschedule(store.data)
                        } else {
                            notificationStatus = "未开启"
                            message = "通知权限没有开启，可以在系统设置里为随心记打开通知。"
                        }
                    }
                } label: {
                    ProfileRow(
                        icon: "bell.badge",
                        title: "通知权限",
                        value: notificationStatus
                    )
                }
                .buttonStyle(.plain)

                Divider().overlay(Theme.line)

                HStack(spacing: 12) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.sage)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("应用锁")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Theme.ink)
                        Text("启动时用面容 ID 或设备密码解锁")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $appLockEnabled)
                        .labelsHidden()
                        .tint(Theme.sage)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)

                Divider().overlay(Theme.line)

                Button {
                    showBackup = true
                } label: {
                    ProfileRow(
                        icon: "externaldrive",
                        title: "备份与恢复",
                        value: "兼容 Android .sxj"
                    )
                }
                .buttonStyle(.plain)

                Divider().overlay(Theme.line)

                Button {
                    message = "随心记 iOS 0.1.0\n本地优先 · 无账号 · 无广告"
                } label: {
                    ProfileRow(icon: "info.circle", title: "关于随心记", value: "0.1.0")
                }
                .buttonStyle(.plain)
            }
            .cardStyle(padding: 0)

            Text("本地优先 · 无账号 · 无广告")
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
        }
        .sheet(isPresented: $showProfileEditor) {
            ProfileEditorView()
        }
        .sheet(isPresented: $showTimetable) {
            TimetableView()
        }
        .sheet(isPresented: $showFocusSettings) {
            FocusSettingsView()
        }
        .sheet(isPresented: $showBackup) {
            BackupSheet()
        }
        .alert("提示", isPresented: messageBinding) {
            Button("好", role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
        .task {
            let status = await NotificationScheduler.authorizationStatus()
            notificationStatus = statusText(status)
        }
    }

    private func statusText(_ status: UNAuthorizationStatus) -> String {
        switch status {
        case .authorized, .provisional, .ephemeral: return "已开启"
        case .denied: return "已关闭"
        default: return "未开启"
        }
    }

    private var themeName: String {
        switch settings.theme {
        case "light": return "浅色"
        case "dark": return "深色"
        default: return "跟随系统"
        }
    }

    private var themeBinding: Binding<String> {
        Binding(
            get: { settings.theme },
            set: { value in
                var copy = settings
                copy.theme = value
                store.updateSettings(copy)
            }
        )
    }

    private var messageBinding: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )
    }

    private func binding(_ keyPath: WritableKeyPath<Settings, Bool>) -> Binding<Bool> {
        Binding(
            get: { settings[keyPath: keyPath] },
            set: { value in
                var copy = settings
                copy[keyPath: keyPath] = value
                store.updateSettings(copy)
            }
        )
    }
}

private struct ProfileCard: View {
    let settings: Settings
    let avatarData: Data?

    var body: some View {
        HStack(spacing: 14) {
            Group {
                if let avatarData, let image = UIImage(data: avatarData) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(Theme.sageDark)
                }
            }
            .frame(width: 62, height: 62)
            .background(Theme.sageSoft, in: Circle())
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 5) {
                Text(settings.nickname.isEmpty ? "生活的记录者" : settings.nickname)
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Text(settings.signature.isEmpty ? "给生活一点留白" : settings.signature)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Image(systemName: "pencil")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.secondary)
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
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

private struct NotificationRow: View {
    let icon: String
    let title: String
    @Binding var isOn: Bool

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
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Theme.sage)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
    }
}

private struct ProfileEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @State private var signature = ""
    @State private var avatar: String?
    @State private var avatarItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                Section("头像") {
                    HStack(spacing: 14) {
                        avatarPreview
                        PhotosPicker(selection: $avatarItem, matching: .images) {
                            Text(avatar == nil ? "选择照片" : "更换照片")
                        }
                        if avatar != nil {
                            Button("移除", role: .destructive) { avatar = nil }
                        }
                    }
                }

                Section("个人信息") {
                    TextField("昵称", text: $nickname)
                    TextField("签名", text: $signature)
                }
            }
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        var settings = store.data.settings
                        settings.nickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                        settings.signature = signature.trimmingCharacters(in: .whitespacesAndNewlines)
                        settings.avatar = avatar
                        store.updateSettings(settings)
                        dismiss()
                    }
                }
            }
            .onAppear {
                nickname = store.data.settings.nickname
                signature = store.data.settings.signature
                avatar = store.data.settings.avatar
            }
            .onChange(of: avatarItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let name = try? store.importImage(data) {
                        avatar = name
                    }
                    avatarItem = nil
                }
            }
        }
    }

    @ViewBuilder
    private var avatarPreview: some View {
        if let avatar,
           let data = store.imageData(for: avatar),
           let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 46))
                .foregroundStyle(Theme.sage)
                .frame(width: 56, height: 56)
        }
    }
}
