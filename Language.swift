import Foundation

enum AppLanguage: String, CaseIterable {
    case system
    case chinese = "zh-Hans"
    case english = "en"

    private static let key = "interfaceLanguage"
    static var current: AppLanguage {
        get { AppLanguage(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .system }
        set {
            if newValue == .system { UserDefaults.standard.removeObject(forKey: key) }
            else { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
        }
    }

    var title: String {
        switch self {
        case .system: return localized("language.system")
        case .chinese: return "简体中文"
        case .english: return "English"
        }
    }

    var bundle: Bundle {
        guard self != .system,
              let url = Bundle.main.url(forResource: rawValue, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return .main }
        return bundle
    }
}

func localized(_ key: String) -> String {
    AppLanguage.current.bundle.localizedString(forKey: key, value: nil, table: nil)
}
