import SwiftUI

@main
struct SuixinjiApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            AppShell()
                .environmentObject(store)
                .tint(Theme.sage)
        }
    }
}
