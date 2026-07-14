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

    // Variantes compactes (iPhone). Même design, resserré sur une colonne.
    static func gutter(_ compact: Bool) -> CGFloat { compact ? 12 : gutter }
    static func sectionSpacing(_ compact: Bool) -> CGFloat { compact ? 22 : sectionSpacing }
    static func pageMargin(_ compact: Bool) -> CGFloat { compact ? 16 : pageMargin }

    /// Fond des cartes : opaque en clair, translucide en sombre.
    static let card = Color(.secondarySystemGroupedBackground)
    static let hairline = Color.primary.opacity(0.06)

    static let accent = Color(red: 0.13, green: 0.47, blue: 0.96)
    static let accentSoft = Color(red: 0.13, green: 0.47, blue: 0.96).opacity(0.12)
}

// MARK: - Largeur disponible

/// Largeur réelle offerte au contenu, injectée par la coquille.
/// La classe de taille ne suffit pas : un iPad 11" en portrait est « regular »
/// mais bien plus étroit qu'un 13" en paysage, et une grille figée y déborde.
private struct PadAvailableWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1024
}

extension EnvironmentValues {
    var padAvailableWidth: CGFloat {
        get { self[PadAvailableWidthKey.self] }
        set { self[PadAvailableWidthKey.self] = newValue }
    }
}

private struct PadWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// Mesure la largeur du contenu **sans participer à sa mise en page**.
/// Un `GeometryReader` qui enveloppe le contenu, lui, en fait partie : pendant une
/// rotation il propage une largeur périmée et la vue reste dimensionnée pour
/// l'orientation précédente. En arrière-plan, il ne peut rien contraindre.
private struct PadMeasuredWidth: ViewModifier {
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .background(
                GeometryReader { geo in
                    Color.clear.preference(key: PadWidthPreferenceKey.self, value: geo.size.width)
                }
            )
            .onPreferenceChange(PadWidthPreferenceKey.self) { newWidth in
                if newWidth > 0 { width = newWidth }
            }
            .environment(\.padAvailableWidth, width > 0 ? width : UIScreen.main.bounds.width)
    }
}

extension View {
    func padMeasuredWidth() -> some View {
        modifier(PadMeasuredWidth())
    }
}

extension PadTheme {
    /// Nombre de colonnes tenant dans `width` pour une carte d'au moins `minimum` points.
    /// `maximum` évite qu'en paysage la grille crée plus de colonnes qu'il n'y a
    /// de cartes, ce qui laisserait des trous en fin de ligne.
    static func columnCount(width: CGFloat, minimum: CGFloat, gutter: CGFloat, maximum: Int) -> Int {
        guard width > 0 else { return 1 }
        let fitting = Int((width + gutter) / (minimum + gutter))
        return min(max(1, fitting), maximum)
    }

    /// En dessous de cette largeur, les paires de cartes côte à côte s'empilent.
    static let stackingThreshold: CGFloat = 760
}

// MARK: - Navigation par glissement latéral

/// Fait défiler les onglets d'un glissement horizontal.
/// `simultaneousGesture` : le geste cohabite avec les défilements et les boutons
/// au lieu de les court-circuiter. Les seuils évitent qu'un défilement vertical
/// un peu oblique change d'onglet par accident.
struct PadSwipeNavigation: ViewModifier {
    @Binding var selectedTab: Int
    let tabCount: Int

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 30, coordinateSpace: .local)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > 70, abs(dx) > abs(dy) * 2 else { return }

                    withAnimation(.easeInOut(duration: 0.22)) {
                        if dx < 0 {
                            selectedTab = min(selectedTab + 1, tabCount - 1)
                        } else {
                            selectedTab = max(selectedTab - 1, 0)
                        }
                    }
                }
        )
    }
}

extension View {
    func padSwipeNavigation(selectedTab: Binding<Int>, tabCount: Int = 5) -> some View {
        modifier(PadSwipeNavigation(selectedTab: selectedTab, tabCount: tabCount))
    }
}

// MARK: - Mise en page d'une page

extension View {
    /// Marges et largeur maximale d'une page. Sur iPhone la page occupe toute
    /// la largeur ; sur iPad elle est centrée et bornée.
    func padPage(compact: Bool) -> some View {
        self
            .frame(maxWidth: compact ? .infinity : PadTheme.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.horizontal, PadTheme.pageMargin(compact))
            .padding(.vertical, PadTheme.pageMargin(compact))
    }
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
