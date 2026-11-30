import SwiftUI

@main
struct SuixinjiApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var appLock = AppLock()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(appLock)
                .tint(Theme.sage)
        }
    }
}
