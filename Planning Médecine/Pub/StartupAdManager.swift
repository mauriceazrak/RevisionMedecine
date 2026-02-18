import Foundation

class StartupAdManager: ObservableObject {
    static let shared = StartupAdManager()
    
    private let launchCountKey = "appLaunchCount"
    private let lastStartupAdShowKey = "lastStartupAdShow"
    private let exitCountKey = "exitCount"
    private let lastExitAdShowKey = "lastExitAdShow"
    
    // Configuration
    private let showStartupAdEveryNLaunches = 3  // Pub tous les 3 lancements
    private let showExitAdEveryNExits = 3        // Pub toutes les 3 fermetures
    
    private init() {}
    
    // MARK: - Pub de démarrage
    func shouldShowStartupAd() -> Bool {
        var launchCount = UserDefaults.standard.integer(forKey: launchCountKey)
        launchCount += 1
        UserDefaults.standard.set(launchCount, forKey: launchCountKey)
        
        let lastAdShow = UserDefaults.standard.integer(forKey: lastStartupAdShowKey)
        let shouldShow = (launchCount - lastAdShow) >= showStartupAdEveryNLaunches
        
        if shouldShow {
            UserDefaults.standard.set(launchCount, forKey: lastStartupAdShowKey)
            print("✅ Pub de démarrage (lancement #\(launchCount))")
        } else {
            print("⏭️ Pas de pub de démarrage (lancement #\(launchCount), dernière: #\(lastAdShow))")
        }
        
        return shouldShow
    }
    
    // MARK: - Pub de sortie
    func shouldShowExitAd() -> Bool {
        var exitCount = UserDefaults.standard.integer(forKey: exitCountKey)
        exitCount += 1
        UserDefaults.standard.set(exitCount, forKey: exitCountKey)
        
        let lastAdShow = UserDefaults.standard.integer(forKey: lastExitAdShowKey)
        let shouldShow = (exitCount - lastAdShow) >= showExitAdEveryNExits
        
        if shouldShow {
            UserDefaults.standard.set(exitCount, forKey: lastExitAdShowKey)
            print("✅ Pub de sortie (sortie #\(exitCount))")
        } else {
            print("⏭️ Pas de pub de sortie (sortie #\(exitCount), dernière: #\(lastAdShow))")
        }
        
        return shouldShow
    }
    
    // MARK: - Reset (pour debug)
    func resetCounters() {
        UserDefaults.standard.set(0, forKey: launchCountKey)
        UserDefaults.standard.set(0, forKey: lastStartupAdShowKey)
        UserDefaults.standard.set(0, forKey: exitCountKey)
        UserDefaults.standard.set(0, forKey: lastExitAdShowKey)
        print("🔄 Compteurs de pub réinitialisés")
    }
}