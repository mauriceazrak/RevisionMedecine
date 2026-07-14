//
//  LanguageSelectorView.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 18/09/2025.
//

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
                    
                    // Language Options - Triées par ordre de préférence
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ForEach(LanguageManager.Language.allCases.sorted(by: { $0.sortOrder < $1.sortOrder }), id: \.self) { language in
                            LanguageRow(
                                language: language,
                                isSelected: languageManager.currentLanguage == language
                            ) {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    languageManager.setLanguage(language)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                }
                .padding(.bottom, ModernDesign.Spacing.lg)
            }
            .navigationTitle(L("settings.language"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("alert.close")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct LanguageRow: View {
    let language: LanguageManager.Language
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ModernCard {
                HStack(spacing: ModernDesign.Spacing.md) {
                    // Flag - Plus grand et plus visible
                    ZStack {
                        Circle()
                            .fill(isSelected ? ModernDesign.Colors.primary.opacity(0.2) : Color.gray.opacity(0.1))
                            .frame(width: 55, height: 55)
                        
                        Text(language.flag)
                            .font(.system(size: 28))
                    }
                    
                    VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                        Text(language.displayName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Text(language.subtitle)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // Indicateur de sélection plus visible
                    if isSelected {
                        ZStack {
                            Circle()
                                .fill(ModernDesign.Colors.success)
                                .frame(width: 30, height: 30)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                }
                .padding(ModernDesign.Spacing.sm)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .opacity(isSelected ? 1.0 : 0.85)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}
