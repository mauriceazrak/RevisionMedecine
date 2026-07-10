//
//  LanguageManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 18/09/2025.
//

import Foundation
import SwiftUI

// MARK: - Notification Extension (doit être au niveau fichier, PAS dans une classe)
extension Notification.Name {
    static let languageChanged = Notification.Name("languageChanged")
}

// MARK: - DateFormatter Extension
extension DateFormatter {
    
    /// Créer un DateFormatter configuré pour la langue actuelle
    static func localized(dateStyle: DateFormatter.Style = .none, timeStyle: DateFormatter.Style = .none) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = dateStyle
        formatter.timeStyle = timeStyle
        
        // Utiliser la langue actuelle de l'app
        let currentLanguage = LanguageManager.shared.currentLanguage
        let localeIdentifier = currentLanguage.rawValue
        formatter.locale = Locale(identifier: localeIdentifier)
        
        return formatter
    }
    
    /// DateFormatter pour dates complètes localisées
    static var localizedFullDate: DateFormatter {
        return localized(dateStyle: .full, timeStyle: .none)
    }
    
    /// DateFormatter pour dates courtes localisées
    static var localizedShortDate: DateFormatter {
        return localized(dateStyle: .short, timeStyle: .none)
    }
    
    /// DateFormatter pour dates moyennes localisées
    static var localizedMediumDate: DateFormatter {
        return localized(dateStyle: .medium, timeStyle: .none)
    }
}

// MARK: - Language Manager
class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    @Published var currentLanguage: Language = .french
    private var currentBundle: Bundle = Bundle.main
    
    enum Language: String, CaseIterable {
        case french = "fr"
        case english = "en"
        case italian = "it"
        case spanish = "es"
        case russian = "ru"
        
        var displayName: String {
            switch self {
            case .french: return "Français"
            case .english: return "English"
            case .italian: return "Italiano"
            case .spanish: return "Español"
            case .russian: return "Русский"
            }
        }
        
        var flag: String {
            switch self {
            case .french: return "🇫🇷"
            case .english: return "🇬🇧"
            case .italian: return "🇮🇹"
            case .spanish: return "🇪🇸"
            case .russian: return "🇷🇺"
            }
        }
        
        var subtitle: String {
            switch self {
            case .french: return "Français"
            case .english: return "English"
            case .italian: return "Italiano"
            case .spanish: return "Español"
            case .russian: return "Русский"
            }
        }
        
        var sortOrder: Int {
            switch self {
            case .french: return 0
            case .english: return 1
            case .italian: return 2
            case .spanish: return 3
            case .russian: return 4
            }
        }
    }
    
    private init() {
        loadSavedLanguage()
    }
    
    private func loadSavedLanguage() {
        if let saved = UserDefaults.standard.string(forKey: "selectedLanguage"),
           let language = Language(rawValue: saved) {
            setLanguage(language)
        }
    }
    
    func debugAvailableBundles() {
        print("=== DEBUGGING BUNDLES ===")
        
        // Lister tous les dossiers .lproj
        let bundleURL = Bundle.main.bundleURL
        do {
            let contents = try FileManager.default.contentsOfDirectory(at: bundleURL, includingPropertiesForKeys: nil)
            for url in contents {
                if url.pathExtension == "lproj" {
                    print("📁 Found: \(url.lastPathComponent)")
                }
            }
        } catch {
            print("❌ Error listing bundle contents: \(error)")
        }
        
        print("Available localizations: \(Bundle.main.localizations)")
        print("Preferred localizations: \(Bundle.main.preferredLocalizations)")
        print("========================")
    }
    
    func setLanguage(_ language: Language) {
        currentLanguage = language
        UserDefaults.standard.set(language.rawValue, forKey: "selectedLanguage")
        
        // Debug pour voir ce qui est disponible
        debugAvailableBundles()
        
        // Mapping des codes de langue vers les noms de dossiers .lproj
        let resourceName: String
        switch language {
        case .french:
            resourceName = "fr"    // Utilise fr.lproj
        case .english:
            resourceName = "en"
        case .italian:
            resourceName = "it"
        case .spanish:
            resourceName = "es"
        case .russian:
            resourceName = "ru"
        }
        
        if let path = Bundle.main.path(forResource: resourceName, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            currentBundle = bundle
            print("✅ Successfully loaded bundle: \(resourceName)")
            
            // Test immédiat
            let testResult = bundle.localizedString(forKey: "today.greeting", value: "TEST", table: nil)
            print("🧪 Test translation for \(language.displayName): \(testResult)")
        } else {
            print("❌ Bundle not found for: \(resourceName), using main bundle")
            currentBundle = Bundle.main
        }
        
        // Force une mise à jour complète de l'interface
        DispatchQueue.main.async {
            self.objectWillChange.send()
            // Notifier les vues qui utilisent des dates pour qu'elles se rafraîchissent
            NotificationCenter.default.post(name: .languageChanged, object: nil)
        }
    }

    func localizedString(for key: String) -> String {
        let result = currentBundle.localizedString(forKey: key, value: nil, table: nil)
        return result != key ? result : key
    }
}

// UNE SEULE fonction L() - supprimez l'autre !
func L(_ key: String) -> String {
    return LanguageManager.shared.localizedString(for: key)
}

struct ThemeSelectorView: View {
    @StateObject private var themeManager = ThemeManager.shared
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    // Header
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [ModernDesign.Colors.primary.opacity(0.2),
                                            ModernDesign.Colors.primary.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "paintpalette.fill")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("theme.title"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("theme.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    // Options de thème
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ForEach(ThemeManager.AppTheme.allCases, id: \.self) { theme in
                            ThemeOptionRow(
                                theme: theme,
                                isSelected: themeManager.currentTheme == theme
                            ) {
                                withAnimation(.spring()) {
                                    themeManager.currentTheme = theme
                                }
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // Bouton fermer
                    GradientButton(L("alert.close"), icon: "xmark.circle.fill") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.top, ModernDesign.Spacing.lg)
                }
                .padding(.bottom, ModernDesign.Spacing.xl)
            }
            .navigationBarHidden(true)
        }
    }
}

struct ThemeOptionRow: View {
    let theme: ThemeManager.AppTheme
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        ModernCard {
            Button(action: action) {
                HStack(spacing: ModernDesign.Spacing.md) {
                    // Icône du thème
                    ZStack {
                        Circle()
                            .fill(isSelected ? ModernDesign.Colors.primary.opacity(0.2) : Color.gray.opacity(0.1))
                            .frame(width: 50, height: 50)
                        
                        Image(systemName: theme.icon)
                            .font(.system(size: 22))
                            .foregroundColor(isSelected ? ModernDesign.Colors.primary : .secondary)
                    }
                    
                    // Nom du thème
                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                        Text(theme.displayName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.primary)
                        
                        if isSelected {
                            Text(L("theme.current"))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                    }
                    
                    Spacer()
                    
                    // Checkmark si sélectionné
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(ModernDesign.Colors.primary)
                            .font(.system(size: 24))
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}
