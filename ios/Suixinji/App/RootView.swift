import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appLock: AppLock
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if appLock.isLocked {
                LockScreen()
            } else {
                AppShell()
            }
        }
        .preferredColorScheme(colorScheme)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                appLock.lockIfEnabled()
            }
        }
    }

    private var colorScheme: ColorScheme? {
        switch store.data.settings.theme {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}

private struct LockScreen: View {
    @EnvironmentObject private var appLock: AppLock

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            VStack(spacing: 24) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.sage)
                    .frame(width: 96, height: 96)
                    .background(Theme.sageSoft, in: Circle())

                VStack(spacing: 8) {
                    Text("随心记已锁定")
                        .font(.system(size: 26, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.ink)
                    Text("用面容 ID、触控 ID 或设备密码解锁")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.secondary)
                }

                Button {
                    Task { await appLock.unlock() }
                } label: {
                    Label("解锁", systemImage: "faceid")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 64)

                if let message = appLock.message {
                    Text(message)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            }
        }
    }
}
