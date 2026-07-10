//
//  ReleaseNotesManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 18/02/2026.
//


//
//  ReleaseNotesManager.swift
//  Planning Médecine
//

import SwiftUI

// MARK: - Gestionnaire des notes de version
class ReleaseNotesManager: ObservableObject {
    static let shared = ReleaseNotesManager()
    
    @Published var shouldShowReleaseNotes = false
    
    private let lastSeenVersionKey = "lastSeenAppVersion"
    
    private init() {
        checkForNewVersion()
    }
    
    /// Vérifie si c'est une nouvelle version et déclenche l'affichage des notes
    func checkForNewVersion() {
        guard let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            return
        }
        
        let lastSeenVersion = UserDefaults.standard.string(forKey: lastSeenVersionKey)
        
        // Si pas de version enregistrée (première installation) ou version différente
        if lastSeenVersion == nil {
            // Première installation - ne pas afficher les release notes
            UserDefaults.standard.set(currentVersion, forKey: lastSeenVersionKey)
        } else if lastSeenVersion != currentVersion {
            // Nouvelle version - afficher les notes
            shouldShowReleaseNotes = true
        }
    }
    
    /// Marque les notes comme vues pour cette version
    func markAsViewed() {
        guard let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            return
        }
        
        UserDefaults.standard.set(currentVersion, forKey: lastSeenVersionKey)
        shouldShowReleaseNotes = false
    }
    
    /// Force l'affichage des notes (pour tester)
    func forceShow() {
        shouldShowReleaseNotes = true
    }
}

// MARK: - Structure d'une note de version
struct ReleaseNote: Identifiable {
    let id = UUID()
    let version: String
    let date: String
    let features: [ReleaseItem]
    let improvements: [ReleaseItem]
    let bugFixes: [ReleaseItem]
}

struct ReleaseItem: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let description: String
}

// MARK: - Données des versions
extension ReleaseNotesManager {
    
    /// Retourne les notes de la version actuelle
    var currentReleaseNotes: ReleaseNote {
        // ✅ À MODIFIER À CHAQUE MISE À JOUR
        ReleaseNote(
            version: "1.1.0",
            date: "Février 2026",
            features: [
                ReleaseItem(
                    icon: "brain.head.profile",
                    title: "Mode Pomodoro",
                    description: "Cycles de 25 min de travail + 5 min de pause pour rester concentré"
                ),
                ReleaseItem(
                    icon: "clock.arrow.circlepath",
                    title: "Historique par sujet",
                    description: "Consulte toutes tes révisions passées avec notes et confiance"
                ),
                ReleaseItem(
                    icon: "chart.bar.fill",
                    title: "Statistiques avancées",
                    description: "Graphiques de confiance, heatmap d'activité et streaks"
                ),
                ReleaseItem(
                    icon: "questionmark.circle.fill",
                    title: "Centre d'aide",
                    description: "Guide complet de toutes les fonctionnalités de l'app"
                ),
                ReleaseItem(
                    icon: "magnifyingglass",
                    title: "Recherche de sujets",
                    description: "Trouve rapidement tes matières par nom ou catégorie"
                )
            ],
            improvements: [
                ReleaseItem(
                    icon: "sparkles",
                    title: "Interface modernisée",
                    description: "Nouveau splash screen animé et design amélioré"
                ),
                ReleaseItem(
                    icon: "globe",
                    title: "Localisations complètes",
                    description: "Toutes les nouvelles fonctionnalités sont traduites en 5 langues"
                )
            ],
            bugFixes: [
                ReleaseItem(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Corrections de bugs",
                    description: "Stabilité améliorée et corrections diverses"
                )
            ]
        )
    }
}