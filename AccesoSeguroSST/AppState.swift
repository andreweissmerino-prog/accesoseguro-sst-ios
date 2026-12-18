import Foundation
import Network
import UIKit

final class AppState: ObservableObject {
    private static let keyScriptUrl = "gas_webapp_url"
    private static let keyKeepScreen = "keep_screen_on"

    @Published var scriptUrl: String {
        didSet {
            UserDefaults.standard.set(scriptUrl, forKey: Self.keyScriptUrl)
        }
    }

    @Published var keepScreenOn: Bool {
        didSet {
            UserDefaults.standard.set(keepScreenOn, forKey: Self.keyKeepScreen)
            applyKeepScreenOn()
        }
    }

    @Published var showSetup: Bool
    @Published var isOnline: Bool = true
    @Published var pageHadError: Bool = false
    @Published var isLoading: Bool = false
    @Published var loadProgress: Double = 0.0
    @Published var reloadToken: UUID = UUID()
    @Published var clearCacheToken: UUID? = nil
    @Published var toastMessage: String? = nil

    private let monitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "pe.accesoseguro.sst.network")

    init() {
        let savedUrl = (UserDefaults.standard.string(forKey: Self.keyScriptUrl) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let savedKeepScreen = UserDefaults.standard.object(forKey: Self.keyKeepScreen) as? Bool ?? true

        self.scriptUrl = savedUrl
        self.keepScreenOn = savedKeepScreen
        self.showSetup = savedUrl.isEmpty

        applyKeepScreenOn()
        startNetworkMonitoring()
    }

    deinit {
        monitor.cancel()
    }

    func applyKeepScreenOn() {
        DispatchQueue.main.async {
            UIApplication.shared.isIdleTimerDisabled = self.keepScreenOn
        }
    }

    func isValidUrl(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.lowercased().hasPrefix("https://"), trimmed.count > 12 else { return false }
        return URL(string: trimmed) != nil
    }

    func saveConfiguration(url: String, keepScreen: Bool) {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        let changed = trimmed != scriptUrl
        self.keepScreenOn = keepScreen
        self.scriptUrl = trimmed
        self.showSetup = false
        self.pageHadError = false
        if changed {
            self.reloadToken = UUID()
        }
        showToast("Configuración guardada")
    }

    func triggerReload() {
        pageHadError = false
        reloadToken = UUID()
    }

    func triggerClearCache() {
        clearCacheToken = UUID()
        showSetup = false
        pageHadError = false
        showToast("Caché y cookies limpiadas")
    }

    func showToast(_ message: String) {
        DispatchQueue.main.async {
            self.toastMessage = message
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
                if self.toastMessage == message {
                    self.toastMessage = nil
                }
            }
        }
    }

    private func startNetworkMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            let online = (path.status == .satisfied)
            DispatchQueue.main.async {
                guard let self = self else { return }
                let wasOffline = !self.isOnline || self.pageHadError
                self.isOnline = online
                if online && wasOffline && !self.scriptUrl.isEmpty && !self.showSetup {
                    self.pageHadError = false
                    self.reloadToken = UUID()
                }
            }
        }
        monitor.start(queue: monitorQueue)
    }
}
