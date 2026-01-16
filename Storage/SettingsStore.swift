import Foundation
import Security
import ServiceManagement

final class SettingsStore: @unchecked Sendable {
    static let shared = SettingsStore()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let storageLocation = "storageLocation"
        static let defaultInputSource = "defaultInputSource"
        static let defaultTemplate = "defaultTemplate"
        static let whisperModel = "whisperModel"
        static let audioFeedbackEnabled = "audioFeedbackEnabled"
        static let launchAtLogin = "launchAtLogin"
    }

    private enum KeychainKeys {
        static let claudeAPIKey = "com.hardcopy.app.claude-api-key"
    }

    // MARK: - Onboarding

    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasCompletedOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }

    // MARK: - Storage

    var storageLocation: String? {
        get { defaults.string(forKey: Keys.storageLocation) }
        set { defaults.set(newValue, forKey: Keys.storageLocation) }
    }

    // MARK: - Input Source

    var defaultInputSource: InputSource {
        get {
            guard let rawValue = defaults.string(forKey: Keys.defaultInputSource),
                  let source = InputSource(rawValue: rawValue) else {
                return .microphone
            }
            return source
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.defaultInputSource)
        }
    }

    // MARK: - Template

    var defaultTemplateID: String? {
        get { defaults.string(forKey: Keys.defaultTemplate) }
        set { defaults.set(newValue, forKey: Keys.defaultTemplate) }
    }

    // MARK: - Whisper Model

    var whisperModel: WhisperModel {
        get {
            guard let rawValue = defaults.string(forKey: Keys.whisperModel),
                  let model = WhisperModel(rawValue: rawValue) else {
                return .base
            }
            return model
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.whisperModel)
        }
    }

    // MARK: - Audio Feedback

    var audioFeedbackEnabled: Bool {
        get { defaults.object(forKey: Keys.audioFeedbackEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.audioFeedbackEnabled) }
    }

    // MARK: - Launch at Login

    var launchAtLogin: Bool {
        get { defaults.bool(forKey: Keys.launchAtLogin) }
        set {
            defaults.set(newValue, forKey: Keys.launchAtLogin)
            updateLaunchAtLogin(newValue)
        }
    }

    private func updateLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Failed to update launch at login: \(error)")
        }
    }

    // MARK: - Claude API Key (Keychain)

    var claudeAPIKey: String? {
        get { getKeychainValue(for: KeychainKeys.claudeAPIKey) }
        set {
            if let value = newValue {
                setKeychainValue(value, for: KeychainKeys.claudeAPIKey)
            } else {
                deleteKeychainValue(for: KeychainKeys.claudeAPIKey)
            }
        }
    }

    // MARK: - Keychain Helpers
    // Using Data Protection Keychain to avoid password prompts during development

    private func setKeychainValue(_ value: String, for key: String) {
        guard let data = value.data(using: .utf8) else { return }

        // Delete existing item first
        deleteKeychainValue(for: key)

        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: "com.hardcopy.app",
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]

        // Use Data Protection Keychain (no password prompts)
        if #available(macOS 10.15, *) {
            query[kSecUseDataProtectionKeychain as String] = true
        }

        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            print("Failed to save to Keychain: \(status)")
        }
    }

    private func getKeychainValue(for key: String) -> String? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: "com.hardcopy.app",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        // Use Data Protection Keychain (no password prompts)
        if #available(macOS 10.15, *) {
            query[kSecUseDataProtectionKeychain as String] = true
        }

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }

        return string
    }

    private func deleteKeychainValue(for key: String) {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: "com.hardcopy.app"
        ]

        // Use Data Protection Keychain
        if #available(macOS 10.15, *) {
            query[kSecUseDataProtectionKeychain as String] = true
        }

        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Validation

    func validateAPIKey(_ key: String) async -> Bool {
        // Simple validation: check if it starts with expected prefix
        guard key.hasPrefix("sk-ant-") else {
            return false
        }

        // Try a simple API call to validate
        let claudeService = ClaudeService(apiKey: key)
        do {
            _ = try await claudeService.validateKey()
            return true
        } catch {
            return false
        }
    }
}

// MARK: - Whisper Model

enum WhisperModel: String, CaseIterable {
    case base = "base"
    case small = "small"
    case medium = "medium"
    case large = "large-v3"

    var displayName: String {
        switch self {
        case .base: return "Base (Fast)"
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large v3 (Best)"
        }
    }

    var whisperKitModelName: String {
        switch self {
        case .base: return "openai_whisper-base"
        case .small: return "openai_whisper-small"
        case .medium: return "openai_whisper-medium"
        case .large: return "openai_whisper-large-v3"
        }
    }

    var approximateSize: String {
        switch self {
        case .base: return "~140 MB"
        case .small: return "~460 MB"
        case .medium: return "~1.5 GB"
        case .large: return "~3 GB"
        }
    }
}
