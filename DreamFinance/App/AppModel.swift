import SwiftUI
import Security
import DreamFinanceCore

enum AppTheme: String, CaseIterable, Identifiable {
    case system, dark, light
    var id: String { rawValue }
    var label: String { self == .system ? "跟隨系統" : self == .dark ? "深色" : "淺色" }
    var colorScheme: ColorScheme? { self == .system ? nil : self == .dark ? .dark : .light }
}

enum SecretKey: String, CaseIterable {
    case finnhub, finmind, claude
}

/// 金鑰只存在裝置的 Keychain。
enum Keychain {
    private static func query(_ key: SecretKey) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "DreamFinance",
         kSecAttrAccount as String: key.rawValue]
    }
    static func read(_ key: SecretKey) -> String {
        var q = query(key)
        q[kSecReturnData as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
    @discardableResult
    static func write(_ key: SecretKey, _ value: String) -> Bool {
        SecItemDelete(query(key) as CFDictionary)
        guard !value.isEmpty else { return true }
        var q = query(key)
        q[kSecValueData as String] = Data(value.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}

@MainActor @Observable
final class AppModel {
    private let defaults = UserDefaults.standard
    let cache = ResponseCache(directory: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("market"))
    private let limiters = MarketDataService.Limiters()
    private(set) var service: MarketDataService
    /// 金鑰或展示模式改變時遞增，讓畫面重新載入。
    private(set) var dataVersion = 0

    var theme: AppTheme { didSet { defaults.set(theme.rawValue, forKey: "theme") } }
    var demoMode: Bool { didSet { defaults.set(demoMode, forKey: "demoMode"); dataVersion += 1 } }
    var refreshMinutes: Int { didSet { defaults.set(refreshMinutes, forKey: "refreshMinutes") } }
    var notificationsEnabled: Bool { didSet { defaults.set(notificationsEnabled, forKey: "notifications") } }
    var autoReports: Bool { didSet { defaults.set(autoReports, forKey: "autoReports") } }
    var showTaiwan: Bool { didSet { defaults.set(showTaiwan, forKey: "showTaiwan") } }
    var showUS: Bool { didSet { defaults.set(showUS, forKey: "showUS") } }
    var claudeModel: String { didSet { defaults.set(claudeModel, forKey: "claudeModel") } }

    init() {
        theme = AppTheme(rawValue: defaults.string(forKey: "theme") ?? "") ?? .dark
        demoMode = defaults.bool(forKey: "demoMode")
        refreshMinutes = max(5, defaults.object(forKey: "refreshMinutes") as? Int ?? 15)
        notificationsEnabled = defaults.bool(forKey: "notifications")
        autoReports = defaults.object(forKey: "autoReports") as? Bool ?? true
        showTaiwan = defaults.object(forKey: "showTaiwan") as? Bool ?? true
        showUS = defaults.object(forKey: "showUS") as? Bool ?? true
        claudeModel = defaults.string(forKey: "claudeModel") ?? ClaudeClient.defaultModel
        service = MarketDataService(keys: ProviderKeys(finnhub: Keychain.read(.finnhub), finmind: Keychain.read(.finmind)),
                                    cache: cache, limiters: limiters)
    }

    func reloadKeys() {
        service = MarketDataService(keys: ProviderKeys(finnhub: Keychain.read(.finnhub), finmind: Keychain.read(.finmind)),
                                    cache: cache, limiters: limiters)
        dataVersion += 1
    }

    var hasClaudeKey: Bool { !Keychain.read(.claude).isEmpty }
    var claude: ClaudeClient { ClaudeClient(apiKey: Keychain.read(.claude), model: claudeModel) }
}
