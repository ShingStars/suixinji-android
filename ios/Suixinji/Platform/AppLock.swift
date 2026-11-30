import Foundation
import LocalAuthentication

@MainActor
final class AppLock: ObservableObject {
    @Published var isLocked: Bool
    @Published var message: String?

    private let key = "ios.appLock"

    var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: key)
    }

    init() {
        isLocked = UserDefaults.standard.bool(forKey: key)
    }

    func lockIfEnabled() {
        if isEnabled {
            isLocked = true
        }
    }

    func unlock() async {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = "这台设备还没有设置面容 ID、触控 ID 或设备密码。"
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "解锁随心记"
            )
            if success {
                isLocked = false
                message = nil
            }
        } catch {
            message = "验证没有完成，可以再试一次。"
        }
    }
}
