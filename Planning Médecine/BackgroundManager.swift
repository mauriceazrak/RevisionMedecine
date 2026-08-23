//
//  BackgroundManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 19/09/2025.
//


import Foundation
import SwiftUI

// MARK: - Background Manager
class BackgroundManager: ObservableObject {
    static let shared = BackgroundManager()
    
    @Published var currentBackground: BackgroundType = .default
    
    private init() {
        loadBackground()
    }
    
    enum BackgroundType: String, CaseIterable {
        case `default` = "default"
        case oceanBreeze = "ocean_breeze"
        case softPink = "soft_pink"
        case lavenderMist = "lavender_mist"
        case mintFresh = "mint_fresh"
        case sunsetGlow = "sunset_glow"
        case peachDream = "peach_dream"
        case sunsetVibes = "sunset_vibes"  // Nouveau fond coucher de soleil
        case nightSky = "night_sky"  // Nouveau fond nuit étoilée
        
        var displayName: String {
            switch self {
            case .default: return L("background.default")
            case .oceanBreeze: return L("background.ocean_breeze")
            case .softPink: return L("background.soft_pink")
            case .lavenderMist: return L("background.lavender_mist")
            case .mintFresh: return L("background.mint_fresh")
            case .sunsetGlow: return L("background.sunset_glow")
            case .peachDream: return L("background.peach_dream")
            case .sunsetVibes: return L("background.sunset_vibes")
            case .nightSky: return L("background.night_sky")
            }
        }
        
        var gradient: LinearGradient {
            switch self {
            case .default:
                return LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemBackground).opacity(0.8),
                        Color(.secondarySystemBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .oceanBreeze:
                return LinearGradient(
                    colors: [
                        Color(red: 0.94, green: 0.98, blue: 1.0),
                        Color(red: 0.88, green: 0.95, blue: 0.98),
                        Color(red: 0.90, green: 0.96, blue: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .softPink:
                return LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.95, blue: 0.96),
                        Color(red: 0.98, green: 0.92, blue: 0.94),
                        Color(red: 1.0, green: 0.94, blue: 0.98)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .lavenderMist:
                return LinearGradient(
                    colors: [
                        Color(red: 0.96, green: 0.94, blue: 1.0),
                        Color(red: 0.93, green: 0.90, blue: 0.98),
                        Color(red: 0.95, green: 0.92, blue: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .mintFresh:
                return LinearGradient(
                    colors: [
                        Color(red: 0.94, green: 1.0, blue: 0.96),
                        Color(red: 0.90, green: 0.98, blue: 0.93),
                        Color(red: 0.92, green: 1.0, blue: 0.95)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .sunsetGlow:
                return LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.96, blue: 0.90),
                        Color(red: 0.98, green: 0.93, blue: 0.88),
                        Color(red: 1.0, green: 0.95, blue: 0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .peachDream:
                return LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.94, blue: 0.90),
                        Color(red: 0.98, green: 0.91, blue: 0.88),
                        Color(red: 1.0, green: 0.93, blue: 0.89)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .sunsetVibes:
                return LinearGradient(
                    colors: [
                        Color(red: 0.20, green: 0.40, blue: 0.80),  // Bleu profond
                        Color(red: 0.40, green: 0.60, blue: 0.90),  // Bleu clair
                        Color(red: 0.90, green: 0.70, blue: 0.40),  // Orange doré
                        Color(red: 1.0, green: 0.80, blue: 0.20),   // Jaune orangé
                        Color(red: 1.0, green: 0.60, blue: 0.70),   // Rose orangé
                        Color(red: 0.95, green: 0.45, blue: 0.60)   // Rose profond
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            case .nightSky:
                return LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.20),  // Bleu nuit très profond
                        Color(red: 0.10, green: 0.10, blue: 0.35),  // Bleu nuit moyen
                        Color(red: 0.15, green: 0.15, blue: 0.45),  // Bleu nuit plus clair
                        Color(red: 0.08, green: 0.08, blue: 0.30)   // Retour vers foncé
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        
        var previewColor: Color {
            switch self {
            case .default: return Color(.systemGray5)
            case .oceanBreeze: return Color(red: 0.88, green: 0.95, blue: 0.98)
            case .softPink: return Color(red: 0.98, green: 0.92, blue: 0.94)
            case .lavenderMist: return Color(red: 0.93, green: 0.90, blue: 0.98)
            case .mintFresh: return Color(red: 0.90, green: 0.98, blue: 0.93)
            case .sunsetGlow: return Color(red: 0.98, green: 0.93, blue: 0.88)
            case .peachDream: return Color(red: 0.98, green: 0.91, blue: 0.88)
            case .sunsetVibes: return Color(red: 0.90, green: 0.70, blue: 0.60)
            case .nightSky: return Color(red: 0.10, green: 0.10, blue: 0.35)
            }
        }

        /// Fonds gratuits d'office ; les autres se débloquent (pub récompensée ou premium).
        var isPremium: Bool {
            switch self {
            case .default, .oceanBreeze, .softPink: return false
            default: return true
            }
        }

        /// Schéma de couleurs imposé au contenu par le fond.
        ///
        /// Les fonds décoratifs ont une luminosité fixe : impossible d'y lire un
        /// texte `.primary` blanc sur un pastel clair (le bug du mode nuit). C'est
        /// donc le fond qui décide de la couleur du texte, pas le réglage jour/nuit.
        /// Seul `.default` est réellement adaptatif et suit le thème de l'utilisateur.
        var forcedColorScheme: ColorScheme? {
            switch self {
            case .default:
                return nil // suit le thème choisi (clair / sombre / système)
            case .nightSky:
                return .dark // fond bleu nuit : texte blanc
            case .oceanBreeze, .softPink, .lavenderMist, .mintFresh,
                 .sunsetGlow, .peachDream, .sunsetVibes:
                return .light // pastels et dégradés clairs : texte foncé
            }
        }
    }

    /// Schéma de couleurs effectif : le fond l'emporte quand il en impose un,
    /// sinon on suit le thème de l'utilisateur.
    func effectiveColorScheme(theme: ThemeManager.AppTheme) -> ColorScheme? {
        currentBackground.forcedColorScheme ?? theme.colorScheme
    }

    /// Un fond premium exige de regarder une pub récompensée à CHAQUE sélection
    /// (il n'y a pas de déblocage permanent). Les utilisateurs premium qui ont
    /// retiré les pubs y accèdent librement.
    func requiresAd(for background: BackgroundType) -> Bool {
        background.isPremium && !PurchaseManager.shared.hasRemovedAds
    }
    
    func setBackground(_ background: BackgroundType) {
        currentBackground = background
        saveBackground()
    }
    
    private func saveBackground() {
        UserDefaults.standard.set(currentBackground.rawValue, forKey: "selectedBackground")
    }
    
    private func loadBackground() {
        if let saved = UserDefaults.standard.string(forKey: "selectedBackground"),
           let background = BackgroundType(rawValue: saved) {
            currentBackground = background
        }
    }
}

// MARK: - Stars View Component
struct StarsView: View {
    @State private var animationOffset: CGFloat = 0
    
    let stars = Array(0..<150).map { _ in
        Star(
            x: CGFloat.random(in: 0...1),
            y: CGFloat.random(in: 0...1),
            size: CGFloat.random(in: 0.5...2.5),
            opacity: Double.random(in: 0.3...1.0),
            twinkleSpeed: Double.random(in: 2...6)
        )
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(stars.indices, id: \.self) { index in
                    let star = stars[index]
                    Circle()
                        .fill(Color.white)
                        .frame(width: star.size, height: star.size)
                        .opacity(star.opacity)
                        .position(
                            x: star.x * geometry.size.width,
                            y: star.y * geometry.size.height
                        )
                        .animation(
                            Animation.easeInOut(duration: star.twinkleSpeed)
                                .repeatForever(autoreverses: true),
                            value: animationOffset
                        )
                }
            }
        }
        .onAppear {
            withAnimation {
                animationOffset = 1.0
            }
        }
    }
}

struct Star {
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let opacity: Double
    let twinkleSpeed: Double
}

// MARK: - Background View Component
struct AppBackground: View {
    @EnvironmentObject var backgroundManager: BackgroundManager
    
    var body: some View {
        ZStack {
            backgroundManager.currentBackground.gradient
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: backgroundManager.currentBackground)
            
            // Ajouter les étoiles pour le fond nuit
            if backgroundManager.currentBackground == .nightSky {
                StarsView()
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
    }
}
