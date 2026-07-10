import Foundation

class StartupAdManager: ObservableObject {
    static let shared = StartupAdManager()
    
    // ✅ MODIFICATION : Clé unique pour compter quand l'app devient active
    private let activeCountKey = "appActiveCount"
    private let lastActiveAdShowKey = "lastActiveAdShow"
    private let exitCountKey = "exitCount"
    private let lastExitAdShowKey = "lastExitAdShow"
    
    // ✅ MODIFICATION : Configuration - Pub toutes les 2 fois que l'app devient active
    private let showActiveAdEveryNTimes = 2      // Pub toutes les 2 fois que l'app devient active
    private let showExitAdEveryNExits = 3        // Pub toutes les 3 fermetures
    
    private init() {}
    
    // MARK: - ✅ NOUVELLE MÉTHODE : Pub quand l'app devient active
    func shouldShowAdOnActive() -> Bool {
        var activeCount = UserDefaults.standard.integer(forKey: activeCountKey)
        activeCount += 1
        UserDefaults.standard.set(activeCount, forKey: activeCountKey)
        
        let lastAdShow = UserDefaults.standard.integer(forKey: lastActiveAdShowKey)
        let shouldShow = (activeCount - lastAdShow) >= showActiveAdEveryNTimes
        
        if shouldShow {
            UserDefaults.standard.set(activeCount, forKey: lastActiveAdShowKey)
            print("✅ Pub au retour actif (activation #\(activeCount))")
        } else {
            print("⏭️ Pas de pub au retour actif (activation #\(activeCount), dernière: #\(lastAdShow))")
        }
        
        return shouldShow
    }
    
    // MARK: - ⚠️ ANCIENNE MÉTHODE (conservée pour compatibilité, mais tu peux la supprimer)
    @available(*, deprecated, message: "Utilise shouldShowAdOnActive() à la place")
    func shouldShowStartupAd() -> Bool {
        return shouldShowAdOnActive()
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
        UserDefaults.standard.set(0, forKey: activeCountKey)
        UserDefaults.standard.set(0, forKey: lastActiveAdShowKey)
        UserDefaults.standard.set(0, forKey: exitCountKey)
        UserDefaults.standard.set(0, forKey: lastExitAdShowKey)
        print("🔄 Compteurs de pub réinitialisés")
    }
    
    // MARK: - ✅ NOUVELLE MÉTHODE : Debug info
    func getDebugInfo() -> String {
        let activeCount = UserDefaults.standard.integer(forKey: activeCountKey)
        let lastActiveAdShow = UserDefaults.standard.integer(forKey: lastActiveAdShowKey)
        let exitCount = UserDefaults.standard.integer(forKey: exitCountKey)
        let lastExitAdShow = UserDefaults.standard.integer(forKey: lastExitAdShowKey)
        
        return """
        📊 État des publicités:
        • Activations: \(activeCount) (dernière pub: #\(lastActiveAdShow))
        • Prochaine pub dans: \(showActiveAdEveryNTimes - (activeCount - lastActiveAdShow)) activation(s)
        • Sorties: \(exitCount) (dernière pub: #\(lastExitAdShow))
        • Prochaine pub sortie dans: \(showExitAdEveryNExits - (exitCount - lastExitAdShow)) sortie(s)
        """
    }
}
