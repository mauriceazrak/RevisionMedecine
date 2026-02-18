import SwiftUI

// MARK: - Language Selector View
struct LanguageSelectorView: View {
    @EnvironmentObject var languageManager: LanguageManager
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView(.vertical) {
                VStack(spacing: ModernDesign.Spacing.lg) {
                    // Header
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [ModernDesign.Colors.primary.opacity(0.2), ModernDesign.Colors.primary.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: "globe")
                                .font(.system(size: 40))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("settings.language"))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        
                        Text(L("settings.language.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, ModernDesign.Spacing.lg)
                    
                    // Language Options
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ForEach(AppLanguage.allCases, id: \.self) { language in
                            LanguageRow(
                                language: language,
                                isSelected: languageManager.currentLanguage == language
                            ) {
                                withAnimation(.spring()) {
                                    languageManager.currentLanguage = language
                                }
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // Close button
                    GradientButton(L("alert.close"), icon: "xmark.circle.fill") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.top, ModernDesign.Spacing.lg)
                }
            }
            .navigationBarHidden(true)
        }
    }
}

struct LanguageRow: View {
    let language: AppLanguage
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ModernCard {
                HStack(spacing: ModernDesign.Spacing.md) {
                    // Flag or icon
                    ZStack {
                        Circle()
                            .fill(isSelected ? ModernDesign.Colors.primary.opacity(0.2) : Color.gray.opacity(0.1))
                            .frame(width: 50, height: 50)
                        
                        if language == .system {
                            Image(systemName: language.flag)
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(isSelected ? ModernDesign.Colors.primary : .secondary)
                        } else {
                            Text(language.flag)
                                .font(.system(size: 24))
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                        Text(language.displayName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        if language == .system {
                            Text("Default system language")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(ModernDesign.Colors.success)
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}