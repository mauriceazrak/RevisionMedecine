import Foundation
import UIKit

class AppUpdateChecker {
    static let shared = AppUpdateChecker()
    
    // ⚠️ REMPLACE PAR TON APP STORE ID
    private let appStoreID = "VOTRE_APP_STORE_ID"  // ← Change ici !
    
    private let lastCheckKey = "lastUpdateCheckDate"
    private let lastVersionKey = "lastKnownVersion"
    private let minimumCheckInterval: TimeInterval = 3600 // 1 heure
    
    private init() {}
    
    // MARK: - Vérification automatique
    
    /// Vérifie les mises à jour en arrière-plan (respecte l'intervalle minimum)
    func checkForUpdatesInBackground() {
        let lastCheck = UserDefaults.standard.double(forKey: lastCheckKey)
        let now = Date().timeIntervalSinceReferenceDate
        
        // Vérifier seulement si ça fait > 1 heure
        guard now - lastCheck > minimumCheckInterval else {
            let nextCheck = Date(timeIntervalSinceReferenceDate: lastCheck + minimumCheckInterval)
            print("⏭️ Prochaine vérification update prévue: \(DateFormatter.localizedString(from: nextCheck, dateStyle: .short, timeStyle: .short))")
            return
        }
        
        print("🔍 Vérification des mises à jour en arrière-plan...")
        checkForUpdates { isUpdateAvailable, newVersion in
            if isUpdateAvailable {
                print("✅ Mise à jour disponible: \(newVersion ?? "?")")
                
                // Envoyer une notification
                DispatchQueue.main.async {
                    NotificationCenter.default.post(
                        name: Notification.Name("UpdateAvailable"),
                        object: newVersion
                    )
                }
            } else {
                print("✅ Application à jour")
            }
            
            // Enregistrer la date de vérification
            UserDefaults.standard.set(now, forKey: self.lastCheckKey)
        }
    }
    
    /// Force une vérification immédiate (ignore l'intervalle)
    func forceCheckNow(completion: @escaping (Bool, String?) -> Void) {
        print("🔍 Vérification forcée des mises à jour...")
        checkForUpdates(completion: completion)
        
        // Enregistrer la date
        UserDefaults.standard.set(Date().timeIntervalSinceReferenceDate, forKey: lastCheckKey)
    }
    
    // MARK: - Logique de vérification
    
    private func checkForUpdates(completion: @escaping (Bool, String?) -> Void) {
        guard let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String else {
            print("❌ Impossible de lire la version actuelle")
            completion(false, nil)
            return
        }
        
        let urlString = "https://itunes.apple.com/lookup?id=\(appStoreID)"
        guard let url = URL(string: urlString) else {
            print("❌ URL invalide")
            completion(false, nil)
            return
        }
        
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                print("❌ Erreur réseau: \(error.localizedDescription)")
                completion(false, nil)
                return
            }
            
            guard let data = data else {
                print("❌ Pas de données reçues")
                completion(false, nil)
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let firstResult = results.first,
                   let appStoreVersion = firstResult["version"] as? String {
                    
                    print("📱 Version actuelle: \(currentVersion)")
                    print("🌐 Version App Store: \(appStoreVersion)")
                    
                    // Comparer les versions
                    let isUpdateAvailable = self.isVersion(appStoreVersion, greaterThan: currentVersion)
                    
                    if isUpdateAvailable {
                        // Sauvegarder la nouvelle version
                        UserDefaults.standard.set(appStoreVersion, forKey: self.lastVersionKey)
                    }
                    
                    completion(isUpdateAvailable, appStoreVersion)
                } else {
                    print("❌ Format JSON invalide")
                    completion(false, nil)
                }
            } catch {
                print("❌ Erreur parsing JSON: \(error)")
                completion(false, nil)
            }
        }
        
        task.resume()
    }
    
    // MARK: - Comparaison de versions
    
    private func isVersion(_ version1: String, greaterThan version2: String) -> Bool {
        let v1Components = version1.split(separator: ".").compactMap { Int($0) }
        let v2Components = version2.split(separator: ".").compactMap { Int($0) }
        
        let maxLength = max(v1Components.count, v2Components.count)
        
        for i in 0..<maxLength {
            let v1Value = i < v1Components.count ? v1Components[i] : 0
            let v2Value = i < v2Components.count ? v2Components[i] : 0
            
            if v1Value > v2Value {
                return true
            } else if v1Value < v2Value {
                return false
            }
        }
        
        return false
    }
    
    // MARK: - Utilitaires
    
    /// Ouvre l'App Store sur la page de l'app
    func openAppStore() {
        let urlString = "https://apps.apple.com/app/id\(appStoreID)"
        guard let url = URL(string: urlString) else {
            print("❌ URL App Store invalide")
            return
        }
        
        UIApplication.shared.open(url, options: [:]) { success in
            if success {
                print("✅ App Store ouvert")
            } else {
                print("❌ Échec ouverture App Store")
            }
        }
    }
    
    /// Reset le cache de vérification (pour debug)
    func resetCheckCache() {
        UserDefaults.standard.removeObject(forKey: lastCheckKey)
        UserDefaults.standard.removeObject(forKey: lastVersionKey)
        print("🔄 Cache de vérification réinitialisé")
    }
    
    /// Obtenir des infos de debug
    func getDebugInfo() -> String {
        let lastCheck = UserDefaults.standard.double(forKey: lastCheckKey)
        let lastVersion = UserDefaults.standard.string(forKey: lastVersionKey) ?? "N/A"
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        
        var info = """
        📊 État vérification mises à jour:
        • Version actuelle: \(currentVersion)
        • Dernière version connue: \(lastVersion)
        """
        
        if lastCheck > 0 {
            let lastCheckDate = Date(timeIntervalSinceReferenceDate: lastCheck)
            info += "\n• Dernière vérification: \(DateFormatter.localizedString(from: lastCheckDate, dateStyle: .short, timeStyle: .short))"
        } else {
            info += "\n• Aucune vérification effectuée"
        }
        
        return info
    }
}