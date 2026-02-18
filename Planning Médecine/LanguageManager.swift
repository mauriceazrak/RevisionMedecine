import Foundation
import SwiftUI

// MARK: - Language Manager
class LanguageManager: ObservableObject {
    @Published var currentLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: "selectedLanguage")
            // Force UI update
            Bundle.setLanguage(currentLanguage.code)
        }
    }
    
    init() {
        let savedLanguage = UserDefaults.standard.string(forKey: "selectedLanguage") ?? AppLanguage.system.rawValue
        self.currentLanguage = AppLanguage(rawValue: savedLanguage) ?? .system
        
        // Set initial language
        if currentLanguage != .system {
            Bundle.setLanguage(currentLanguage.code)
        }
    }
}

enum AppLanguage: String, CaseIterable {
    case system = "system"
    case french = "fr"
    case english = "en"
    
    var displayName: String {
        switch self {
        case .system:
            return NSLocalizedString("language.system", comment: "System language")
        case .french:
            return "Français"
        case .english:
            return "English"
        }
    }
    
    var code: String {
        switch self {
        case .system:
            return Locale.current.language.languageCode?.identifier ?? "en"
        case .french:
            return "fr"
        case .english:
            return "en"
        }
    }
    
    var flag: String {
        switch self {
        case .system:
            return "globe"
        case .french:
            return "🇫🇷"
        case .english:
            return "🇺🇸"
        }
    }
}

// MARK: - Bundle Extension for Dynamic Language Change
extension Bundle {
    private static var bundle: Bundle!
    
    public static func localizedBundle() -> Bundle {
        if bundle == nil {
            return Bundle.main
        }
        return bundle
    }
    
    public static func setLanguage(_ language: String) {
        defer {
            object_setClass(Bundle.main, AnyLanguageBundle.self)
        }
        
        guard let path = Bundle.main.path(forResource: language, ofType: "lproj") else {
            bundle = Bundle.main
            return
        }
        
        bundle = Bundle(path: path) ?? Bundle.main
    }
}

class AnyLanguageBundle: Bundle {
    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        return Bundle.localizedBundle().localizedString(forKey: key, value: value, table: tableName)
    }
}

// MARK: - Localized String Helper
func L(_ key: String, comment: String = "") -> String {
    return NSLocalizedString(key, bundle: Bundle.localizedBundle(), comment: comment)
}