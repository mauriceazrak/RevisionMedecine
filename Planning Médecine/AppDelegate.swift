import SwiftUI
import UIKit
import GoogleMobileAds
import AdSupport
import AppTrackingTransparency


// Le point d'entrée traditionnel pour les initialisations très précoces
class AppDelegate: NSObject, UIApplicationDelegate {
    
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        // 🧪 CODE TEMPORAIRE - Obtenir le Device ID pour tests AdMob
        let deviceID = ASIdentifierManager.shared().advertisingIdentifier.uuidString
        print("📱 DEVICE ID POUR ADMOB: \(deviceID)")
        print("📋 Copiez cet ID et ajoutez-le dans AdMob Console → Paramètres → Appareils de test")
        
        print("✅ AppDelegate: Configuration terminée, en attente ATT.")
        
        return true
    }
}


// 🆕 Extension pour gérer la demande ATT
extension AppDelegate {
    
    /// Demande la permission de tracking (doit être appelée depuis une vue active)
    func requestTrackingPermission() { // NON-STATIQUE
        
        // C'est déjà une bonne pratique d'être sur le Main Thread, mais on s'assure que tout est géré correctement
        // en demandant le dispatch au début.
        guard Thread.isMainThread else {
            DispatchQueue.main.async {
                self.requestTrackingPermission()
            }
            return
        }
        
        // 1. Vérifier si l'initialisation AdMob est nécessaire (non-premium, non initialisé)
        guard AdMobManager.shared.canInitialize() else {
            print("ℹ️ Utilisateur premium ou déjà initialisé - Skip ATT")
            return
        }
        
        // Étape 1 : recueillir le consentement RGPD (UMP) AVANT l'ATT et AdMob.
        ConsentManager.shared.gatherConsent { [weak self] canRequestAds in
            if !canRequestAds {
                // Filet de sécurité : même si le consentement n'est pas accordé ou pas
                // encore disponible (message UMP non publié), on initialise AdMob quand
                // même — il servira des pubs non personnalisées. Évite de couper TOUTE
                // pub, notamment en Europe.
                print("ℹ️ UMP: canRequestAds=false — initialisation AdMob quand même (pubs non personnalisées)")
            }
            self?.requestATTAndInitialize()
        }
    }

    /// Étape 2 : demande l'ATT (iOS 14+) puis initialise AdMob.
    private func requestATTAndInitialize() {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.requestATTAndInitialize() }
            return
        }

        // Logique iOS 14+
        if #available(iOS 14, *) {
            
            let trackingStatus = ATTrackingManager.trackingAuthorizationStatus
            
            // Si le statut est déjà connu, on initialise directement AdMob (sans afficher l'invite)
            if trackingStatus != .notDetermined {
                print("ℹ️ ATT: Statut déjà déterminé (\(trackingStatus.rawValue)), initialisation AdMob")
                let trackingAuthorized = (trackingStatus == .authorized)
                
                // IMPORTANT : Pour le chargement initial d'AdMob, vous devriez appeler `initialize`
                // après que l'UI a eu le temps de s'afficher (sinon AdMob peut planter)
                DispatchQueue.main.async {
                    AdMobManager.shared.initialize(withTracking: trackingAuthorized)
                }
                return
            }
            
            // 3. Afficher l'invite ATT si le statut est .notDetermined
            print("❓ ATT: Statut non déterminé, affichage de l'invite...")
            
            // On utilise un petit délai pour être certain que la fenêtre racine est prête
            // et que l'invite ATT ne s'affiche pas sur un écran noir.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                ATTrackingManager.requestTrackingAuthorization { status in
                    
                    // On revient sur la queue principale pour l'initialisation d'AdMob
                    DispatchQueue.main.async {
                        let trackingAuthorized = (status == .authorized)
                        
                        switch status {
                        case .authorized:
                            print("✅ ATT: Tracking autorisé par l'utilisateur")
                        case .denied, .restricted:
                            print("❌ ATT: Tracking refusé ou restreint")
                        default:
                            break
                        }
                        
                        // ✅ Initialisation de AdMob avec le résultat du tracking
                        AdMobManager.shared.initialize(withTracking: trackingAuthorized)
                    }
                }
            }
            
        } else {
            // iOS 13 ou inférieur
            print("✅ iOS < 14: Initialisation AdMob directe (ATT non requis)")
            AdMobManager.shared.initialize(withTracking: true)
        }
    }
}

// ✅ NOUVELLE EXTENSION : Gestion de l'interstitiel
extension AppDelegate {
    
    /// Affiche l'interstitiel si AdMob est prêt
    func showInterstitialIfNeeded() {
        // Vérifier qu'on est sur le main thread
        guard Thread.isMainThread else {
            DispatchQueue.main.async {
                self.showInterstitialIfNeeded()
            }
            return
        }
        
        // Vérifier que l'utilisateur n'a pas acheté la suppression des pubs
        guard !PurchaseManager.shared.hasRemovedAds else {
            print("ℹ️ Interstitiel: Utilisateur premium, pas de pub")
            return
        }
        
        // Obtenir le rootViewController
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            print("❌ Impossible d'obtenir le rootViewController")
            return
        }
        
        // Demander à AdMobManager d'afficher l'interstitiel
        print("📺 AppDelegate: Demande d'affichage de l'interstitiel...")
        AdMobManager.shared.showInterstitialAd(from: rootViewController)
    }
}
