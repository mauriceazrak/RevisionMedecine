//
//  AppUpdateChecker.swift
//  Planning Médecine
//

import Foundation
import UIKit

class AppUpdateChecker {
    static let shared = AppUpdateChecker()
    
    private let appStoreURL = "https://apps.apple.com/app/6752375689" // ✅ À REMPLACER
    private let lookupURL = "https://itunes.apple.com/lookup?bundleId="
    
    private init() {}
    
    /// Vérifie les mises à jour en arrière-plan
    func checkForUpdatesInBackground() {
        Task {
            await checkForUpdate()
        }
    }
    
    /// Vérifie si une mise à jour est disponible sur l'App Store
    @MainActor
    private func checkForUpdate() async {
        guard let bundleId = Bundle.main.bundleIdentifier,
              let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            print("❌ Impossible de récupérer les infos de l'app")
            return
        }
        
        print("🔍 Vérification des mises à jour...")
        print("📱 Version actuelle: \(currentVersion)")
        print("📦 Bundle ID: \(bundleId)")
        
        // URL de l'API iTunes
        let urlString = lookupURL + bundleId
        
        guard let url = URL(string: urlString) else {
            print("❌ URL invalide")
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]],
               let firstResult = results.first,
               let appStoreVersion = firstResult["version"] as? String {
                
                print("🏪 Version App Store: \(appStoreVersion)")
                
                // Comparer les versions
                if isNewerVersion(appStoreVersion, than: currentVersion) {
                    print("✅ Nouvelle version disponible: \(appStoreVersion)")
                    
                    // Envoyer une notification
                    NotificationCenter.default.post(
                        name: Notification.Name("UpdateAvailable"),
                        object: appStoreVersion
                    )
                } else {
                    print("ℹ️ App à jour (version \(currentVersion))")
                }
            } else {
                print("⚠️ Aucune info trouvée sur l'App Store (app pas encore publiée ?)")
            }
            
        } catch {
            print("❌ Erreur lors de la vérification: \(error.localizedDescription)")
        }
    }
    
    /// Compare deux versions (ex: "1.2.0" vs "1.1.0")
    private func isNewerVersion(_ appStoreVersion: String, than currentVersion: String) -> Bool {
        let appStoreComponents = appStoreVersion.split(separator: ".").compactMap { Int($0) }
        let currentComponents = currentVersion.split(separator: ".").compactMap { Int($0) }
        
        // Comparer chaque composant (majeur.mineur.patch)
        for i in 0..<max(appStoreComponents.count, currentComponents.count) {
            let appStoreNum = i < appStoreComponents.count ? appStoreComponents[i] : 0
            let currentNum = i < currentComponents.count ? currentComponents[i] : 0
            
            if appStoreNum > currentNum {
                return true // Version App Store plus récente
            } else if appStoreNum < currentNum {
                return false // Version actuelle plus récente (cas rare)
            }
            // Si égaux, continue avec le composant suivant
        }
        
        return false // Versions identiques
    }
    
    /// Ouvre l'App Store sur la page de l'app
    func openAppStore() {
        guard let url = URL(string: appStoreURL) else {
            print("❌ URL App Store invalide")
            return
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}
