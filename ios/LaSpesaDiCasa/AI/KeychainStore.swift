import Foundation
import Security

/// Port of src/lib/aiSettings.ts. Each service's key lives only in this device's Keychain (never
/// in the SwiftData store, never in backups). The "setup prompt dismissed" flag is a plain default.
enum KeychainStore {
    private static let service = "it.waltervelardo.laspesadicasa"
    /// Kept from the Gemini-only version, so an install that already said "Non ora" is not asked again.
    private static let dismissedKey = "geminiSetupPromptDismissed"

    /// The Gemini account name predates the other services: keep it, so a saved key keeps working.
    private static func account(_ provider: AIProvider) -> String {
        switch provider {
        case .gemini: "gemini-api-key"
        case .opencodeGo: "opencode-go-api-key"
        }
    }

    private static func base(_ provider: AIProvider) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account(provider),
        ]
    }

    static func apiKey(_ provider: AIProvider) -> String? {
        var query = base(provider)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func saveApiKey(_ apiKey: String, for provider: AIProvider) throws {
        let normalized = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { throw AIError.message("Inserisci la chiave API.") }
        SecItemDelete(base(provider) as CFDictionary)
        var add = base(provider)
        add[kSecValueData as String] = Data(normalized.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw AIError.message("Non sono riuscito a salvare la chiave.") }
        dismissSetupPrompt()
        NotificationCenter.default.post(name: .aiSettingsChanged, object: nil)
    }

    static func removeApiKey(_ provider: AIProvider) {
        SecItemDelete(base(provider) as CFDictionary)
        NotificationCenter.default.post(name: .aiSettingsChanged, object: nil)
    }

    static var hasDismissedSetupPrompt: Bool { UserDefaults.standard.bool(forKey: dismissedKey) }

    static func dismissSetupPrompt() { UserDefaults.standard.set(true, forKey: dismissedKey) }
}
