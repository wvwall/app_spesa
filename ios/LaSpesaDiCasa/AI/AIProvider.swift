import Foundation

/// The service behind the AI suggestions. The choice and the OpenCode Go model are preferences of
/// this device (UserDefaults); the keys live in the Keychain. None of them goes into backups.
enum AIProvider: String, CaseIterable, Identifiable {
    case gemini
    case opencodeGo

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .gemini: "Google Gemini"
        case .opencodeGo: "OpenCode Go"
        }
    }

    /// For row values and short messages.
    var nomeBreve: String {
        switch self {
        case .gemini: "Gemini"
        case .opencodeGo: "OpenCode Go"
        }
    }

    /// Where the user creates a key.
    var urlChiave: URL? {
        switch self {
        case .gemini: URL(string: "https://aistudio.google.com/app/apikey")
        case .opencodeGo: URL(string: "https://opencode.ai/auth")
        }
    }
}

enum AISettings {
    private static let providerKey = "aiProvider"
    private static let opencodeModelKey = "opencodeGoModel"

    /// Gemini until the user picks another service, so existing installs keep working as before.
    static var provider: AIProvider {
        get { UserDefaults.standard.string(forKey: providerKey).flatMap(AIProvider.init(rawValue:)) ?? .gemini }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: providerKey)
            NotificationCenter.default.post(name: .aiSettingsChanged, object: nil)
        }
    }

    /// The OpenCode Go model id. Nil until the user picks one, or the app picks a cheap one from
    /// the plan's catalog on first use (see `OpenCodeGoTransport.consigliato`).
    static var opencodeModel: String? {
        get { UserDefaults.standard.string(forKey: opencodeModelKey) }
        set {
            UserDefaults.standard.set(newValue, forKey: opencodeModelKey)
            NotificationCenter.default.post(name: .aiSettingsChanged, object: nil)
        }
    }
}

extension Notification.Name {
    /// A key, the service or the OpenCode Go model changed.
    static let aiSettingsChanged = Notification.Name("aiSettingsChanged")
}
