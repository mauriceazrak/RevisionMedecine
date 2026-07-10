//
//  ReleaseNotesView.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 18/02/2026.
//


//
//  ReleaseNotesView.swift
//  Planning Médecine
//

import SwiftUI

struct ReleaseNotesView: View {
    @ObservedObject var releaseManager = ReleaseNotesManager.shared
    @ObservedObject private var languageManager = LanguageManager.shared
    
    var onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            // Fond semi-transparent
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    dismissNotes()
                }
            
            VStack(spacing: 0) {
                Spacer()
                
                // Carte principale
                ScrollView {
                    VStack(spacing: ModernDesign.Spacing.lg) {
                        
                        // Header avec icône
                        headerSection
                        
                        let notes = releaseManager.currentReleaseNotes
                        
                        // Nouvelles fonctionnalités
                        if !notes.features.isEmpty {
                            sectionView(
                                title: L("release.features"),
                                items: notes.features,
                                color: ModernDesign.Colors.success
                            )
                        }
                        
                        // Améliorations
                        if !notes.improvements.isEmpty {
                            sectionView(
                                title: L("release.improvements"),
                                items: notes.improvements,
                                color: ModernDesign.Colors.primary
                            )
                        }
                        
                        // Corrections
                        if !notes.bugFixes.isEmpty {
                            sectionView(
                                title: L("release.bugfixes"),
                                items: notes.bugFixes,
                                color: ModernDesign.Colors.warning
                            )
                        }
                        
                        // Bouton de fermeture
                        Button {
                            dismissNotes()
                        } label: {
                            Text(L("release.got_it"))
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    LinearGradient(
                                        colors: [ModernDesign.Colors.primary, ModernDesign.Colors.accent],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(ModernDesign.CornerRadius.md)
                        }
                        .padding(.top, ModernDesign.Spacing.md)
                    }
                    .padding(ModernDesign.Spacing.lg)
                }
                .background(Color(.systemBackground))
                .cornerRadius(ModernDesign.CornerRadius.xl, corners: [.topLeft, .topRight])
                .frame(maxHeight: UIScreen.main.bounds.height * 0.85)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in }
    }
    
    // MARK: - Header
    private var headerSection: some View {
        VStack(spacing: ModernDesign.Spacing.md) {
            // Badge "Nouveau"
            Text(L("release.whats_new"))
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(LinearGradient(
                            colors: [ModernDesign.Colors.success, ModernDesign.Colors.primary],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                )
            
            // Icône principale
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [ModernDesign.Colors.primary.opacity(0.2),
                                    ModernDesign.Colors.primary.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 36))
                    .foregroundColor(ModernDesign.Colors.primary)
            }
            
            // Version
            let notes = releaseManager.currentReleaseNotes
            VStack(spacing: 4) {
                Text(L("release.version_title"))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("\(notes.version) • \(notes.date)")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Section
    private func sectionView(title: String, items: [ReleaseItem], color: Color) -> some View {
        VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
            // Titre de section
            HStack(spacing: ModernDesign.Spacing.sm) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
            }
            
            // Items
            VStack(spacing: ModernDesign.Spacing.sm) {
                ForEach(items) { item in
                    ReleaseItemRow(item: item, color: color)
                }
            }
        }
    }
    
    private func dismissNotes() {
        withAnimation(.spring()) {
            releaseManager.markAsViewed()
            onDismiss()
        }
    }
}

// MARK: - Ligne d'item
struct ReleaseItemRow: View {
    let item: ReleaseItem
    let color: Color
    
    var body: some View {
        HStack(alignment: .top, spacing: ModernDesign.Spacing.md) {
            // Icône
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Image(systemName: item.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(color)
            }
            
            // Texte
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(item.description)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding(ModernDesign.Spacing.sm)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(ModernDesign.CornerRadius.md)
    }
}

// MARK: - Extension pour coins arrondis spécifiques
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}