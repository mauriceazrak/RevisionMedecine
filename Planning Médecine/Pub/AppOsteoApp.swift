//
//  MODIFICATIONS À APPORTER À AppOsteoApp.swift
//  Pour intégrer ATT et AdMob correctement
//

import SwiftUI
import CoreData
import StoreKit
// ✅ AJOUTER CES IMPORTS
import AppTrackingTransparency
import GoogleMobileAds

@main
struct AppOsteoApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @StateObject private var languageManager = LanguageManager.shared
    
    // ✅ NOUVEAU : Gestionnaire ATT
    @StateObject private var attManager = ATTManager.shared
    
    // ✅ NOUVEAU : Contrôle affichage permission ATT
    @AppStorage("hasShownATTRequest") private var hasShownATTRequest = false
    @State private var showATTRequest = false
    
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(themeManager)
                .environmentObject(subscriptionManager)
                .environmentObject(languageManager)
                .environmentObject(attManager)  // ✅ NOUVEAU
                .languageAware()
                .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ShowVIPCodeView"))) { _ in
                    print("Demande d'ouverture vue VIP iOS via notification")
                }
                .onAppear {
                    performStartupSequence()
                }
                // ✅ NOUVEAU : Sheet pour demander ATT
                .sheet(isPresented: $showATTRequest) {
                    ATTPermissionView(isPresented: $showATTRequest)
                        .interactiveDismissDisabled()  // Empêche de fermer sans répondre
                }
        }
        .onChange(of: scenePhase) { newPhase in
            handleScenePhaseChange(newPhase)
        }
    }
    
    // MARK: - Gestion des phases de l'application
    private func handleScenePhaseChange(_ newPhase: ScenePhase) {
        switch newPhase {
        case .background:
            persistenceController.save()
            print("📱 App passée en arrière-plan")
        case .active:
            print("✅ App redevenue active")
            
            // ✅ NOUVEAU : Vérifier si on doit demander ATT
            checkAndRequestATTIfNeeded()
            
            Task {
                await SyncedPreferencesManager.shared.forceSync()
            }
        case .inactive:
            print("⏸️ App inactive")
        @unknown default:
            break
        }
    }
    
    // MARK: - ✅ NOUVELLE MÉTHODE : Vérifier et demander ATT
    private func checkAndRequestATTIfNeeded() {
        // Attendre iOS 14+
        guard #available(iOS 14, *) else { return }
        
        // Ne demander qu'une seule fois
        guard !hasShownATTRequest else {
            print("ℹ️ ATT déjà demandé précédemment")
            return
        }
        
        // Vérifier le statut actuel
        let status = ATTrackingManager.trackingAuthorizationStatus
        
        if status == .notDetermined {
            print("🔒 ATT non déterminé → Affichage du sheet explicatif")
            
            // Attendre 2 secondes après le lancement pour une meilleure UX
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                showATTRequest = true
                hasShownATTRequest = true
            }
        } else {
            print("ℹ️ ATT déjà répondu : \(attManager.trackingStatusDescription)")
            hasShownATTRequest = true
            
            // Initialiser AdMob selon le statut
            initializeAdMobBasedOnATT(status: status)
        }
    }
    
    // MARK: - ✅ NOUVELLE MÉTHODE : Initialiser AdMob selon ATT
    private func initializeAdMobBasedOnATT(status: ATTrackingManager.AuthorizationStatus) {
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("🎯 INITIALISATION ADMOB")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        
        if status == .authorized {
            print("✅ Tracking autorisé → AdMob complet")
            GADMobileAds.sharedInstance().start(completionHandler: nil)
        } else {
            print("⚠️ Tracking non autorisé → AdMob mode limité")
            // AdMob fonctionne quand même mais avec des pubs contextuelles
            GADMobileAds.sharedInstance().start(completionHandler: nil)
        }
        
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")
    }
    
    // MARK: - Séquence de démarrage
    private func performStartupSequence() {
        print("=== 🚀 DÉMARRAGE RAPIDE AppOsteo ===")
        
        logStartupInfo()
        
        // ✅ MODIFICATION : Ne PAS initialiser AdMob ici
        // On attend la réponse ATT
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            Task {
                await SyncedPreferencesManager.shared.forceSync()
                print("☁️ Sync préférences lancée (arrière-plan)")
            }
        }
        
        print("=== ✅ APP PRÊTE EN \(Date()) ===")
    }
    
    // MARK: - Informations de démarrage
    private func logStartupInfo() {
        let device = UIDevice.current
        print("📱 Device: \(device.model)")
        print("📱 iOS: \(device.systemVersion)")
        print("📱 Idiom: \(device.userInterfaceIdiom == .phone ? "iPhone" : "iPad")")
        
        print("☁️ CloudKit configuré")
        print("💳 SubscriptionManager initialisé")
        print("🌐 LanguageManager initialisé")
        print("🎨 ThemeManager initialisé")
        print("🔒 ATTManager initialisé")  // ✅ NOUVEAU
    }
}


// MARK: - ✅ EXEMPLE D'UTILISATION DANS UNE VUE
/*

struct HomeView: View {
    @EnvironmentObject var attManager: ATTManager
    
    var body: some View {
        VStack {
            Text("Statut tracking: \(attManager.trackingStatusDescription)")
            
            if attManager.canTrack {
                // Afficher les pubs personnalisées
                AdMobBannerView()
            } else {
                // Afficher les pubs contextuelles ou un message
                Text("Pubs contextuelles activées")
            }
        }
    }
}

*/