//
//  PadDesign.swift
//  Planning Médecine
//
//  Jetons de design et détection de plateforme pour la mise en page iPad.
//  L'iPhone continue d'utiliser ContentView + AnimatedTabView sans changement.
//

import SwiftUI

// MARK: - Détection de la mise en page

enum PadLayout {
    /// Vrai uniquement sur iPad en largeur régulière.
    /// En Slide Over ou Split View étroit, l'app retombe volontairement sur la
    /// mise en page iPhone, mieux adaptée à une colonne compacte.
    static func isActive(_ horizontalSizeClass: UserInterfaceSizeClass?) -> Bool {
        UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
    }
}

// MARK: - Jetons visuels

enum PadTheme {
    static let sidebarWidth: CGFloat = 96
    static let contentMaxWidth: CGFloat = 1100

    static let cardRadius: CGFloat = 20
    static let tileRadius: CGFloat = 16

    static let gutter: CGFloat = 20
    static let sectionSpacing: CGFloat = 28
    static let pageMargin: CGFloat = 32

    /// Fond des cartes : opaque en clair, translucide en sombre.
    static let card = Color(.secondarySystemGroupedBackground)
    static let hairline = Color.primary.opacity(0.06)

    static let accent = Color(red: 0.13, green: 0.47, blue: 0.96)
    static let accentSoft = Color(red: 0.13, green: 0.47, blue: 0.96).opacity(0.12)
}

// MARK: - Carte iPad

struct PadCard<Content: View>: View {
    var padding: CGFloat = 20
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PadTheme.card, in: RoundedRectangle(cornerRadius: PadTheme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: PadTheme.cardRadius, style: .continuous)
                    .stroke(PadTheme.hairline, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
    }
}

// MARK: - Style d'un cours (icône + couleur)

enum SubjectStyle {
    /// Palette de la maquette : une teinte stable par matière.
    private static let palette: [Color] = [
        Color(red: 0.45, green: 0.31, blue: 0.85), // violet
        Color(red: 0.13, green: 0.70, blue: 0.45), // vert
        Color(red: 0.96, green: 0.52, blue: 0.13), // orange
        Color(red: 0.91, green: 0.30, blue: 0.47), // rose
        Color(red: 0.13, green: 0.47, blue: 0.96), // bleu
        Color(red: 0.02, green: 0.65, blue: 0.72)  // cyan
    ]

    static func icon(for categoryKey: String) -> String {
        switch categoryKey {
        case "anatomy": return "figure.stand"
        case "physiology": return "heart.fill"
        case "biochemistry": return "flask.fill"
        case "biophysics": return "atom"
        case "biostatistics": return "chart.bar.fill"
        default: return "book.fill"
        }
    }

    /// Couleur déterministe : même matière = même teinte à chaque lancement.
    static func color(for categoryKey: String) -> Color {
        switch categoryKey {
        case "anatomy": return palette[0]
        case "biochemistry": return palette[1]
        case "physiology": return palette[2]
        case "biophysics": return palette[4]
        case "biostatistics": return palette[5]
        default:
            let hash = abs(categoryKey.unicodeScalars.reduce(0) { $0 &+ Int($1.value) })
            return palette[hash % palette.count]
        }
    }
}

// MARK: - Barre de progression

struct PadProgressBar: View {
    let ratio: Double
    let color: Color
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(color.opacity(0.15))

                Capsule()
                    .fill(color)
                    .frame(width: max(0, min(1, ratio)) * geo.size.width)
            }
        }
        .frame(height: height)
    }
}
