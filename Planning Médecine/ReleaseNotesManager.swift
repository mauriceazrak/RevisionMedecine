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

    /// Notes affichées au premier lancement suivant une mise à jour.
    ///
    /// ✅ À CHAQUE VERSION : il suffit de réécrire les chaînes `release.current.*`
    /// dans les cinq fichiers Localizable.strings (et d'ajuster la liste ci-dessous
    /// si le nombre de points change). Le numéro de version est lu depuis le bundle,
    /// il ne peut donc pas se désynchroniser.
    var currentReleaseNotes: ReleaseNote {
        ReleaseNote(
            version: AppVersion.shortVersion,
            date: L("release.current.date"),
            features: [
                ReleaseItem(
                    icon: "sparkles",
                    title: L("release.current.f1.title"),
                    description: L("release.current.f1.desc")
                ),
                ReleaseItem(
                    icon: "ipad.landscape",
                    title: L("release.current.f2.title"),
                    description: L("release.current.f2.desc")
                ),
                ReleaseItem(
                    icon: "hand.draw.fill",
                    title: L("release.current.f3.title"),
                    description: L("release.current.f3.desc")
                ),
                ReleaseItem(
                    icon: "calendar",
                    title: L("release.current.f4.title"),
                    description: L("release.current.f4.desc")
                ),
                ReleaseItem(
                    icon: "chart.line.uptrend.xyaxis",
                    title: L("release.current.f5.title"),
                    description: L("release.current.f5.desc")
                )
            ],
            improvements: [
                ReleaseItem(
                    icon: "checkmark.circle.fill",
                    title: L("release.current.i1.title"),
                    description: L("release.current.i1.desc")
                ),
                ReleaseItem(
                    icon: "target",
                    title: L("release.current.i2.title"),
                    description: L("release.current.i2.desc")
                )
            ],
            bugFixes: [
                ReleaseItem(
                    icon: "wrench.and.screwdriver.fill",
                    title: L("release.current.b1.title"),
                    description: L("release.current.b1.desc")
                )
            ]
        )
    }
}