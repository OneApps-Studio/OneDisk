import Combine
import Foundation
import ServiceManagement

@MainActor
final class LoginItemController: ObservableObject {
    @Published var isEnabled: Bool
    @Published private(set) var message: String?
    private var isApplyingStatus = false

    init() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func apply(_ requestedValue: Bool) {
        guard !isApplyingStatus else { return }
        do {
            if requestedValue {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            synchronize()
            message = isEnabled
                ? String(localized: "OneDisk will launch when you log in.")
                : nil
        } catch {
            synchronize()
            message = error.localizedDescription
        }
    }

    private func synchronize() {
        isApplyingStatus = true
        isEnabled = SMAppService.mainApp.status == .enabled
        Task { @MainActor [weak self] in
            await Task.yield()
            self?.isApplyingStatus = false
        }
    }
}
