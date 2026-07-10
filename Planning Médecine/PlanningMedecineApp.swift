import SwiftUI
import CoreData

@main
struct PlanningMedecineApp: App {
    
    // ⚠️ CRITIQUE : Connecter l'AppDelegate pour l'initialisation précoce d'AdMob
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    let persistenceController = PersistenceController.shared
    @StateObject private var languageManager = LanguageManager.shared
    @StateObject private var backgroundManager = BackgroundManager.shared
    @StateObject private var purchaseManager = PurchaseManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    
    // ✅ Surveiller le cycle de vie de l'app
    @Environment(\.scenePhase) private var scenePhase
    
    // ✅ NOUVEAU : États pour la mise à jour
    @State private var showUpdateAlert = false
    @State private var newVersion: String = ""
    
    var body: some Scene {
        WindowGroup {
            ContentView()
            
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(languageManager)
                .environmentObject(backgroundManager)
                .environmentObject(purchaseManager)
                .environmentObject(ThemeManager.shared)
                .onAppear {
                    appDelegate.requestTrackingPermission()
                    
                    // Vérifier l'achat pour les acheteurs
                    checkEarlyAdopterStatus()
                    
                    // ✅ NOUVEAU : Vérifier les mises à jour au lancement (après 3 secondes)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                        checkForUpdatesOnLaunch()
                    }
                }
                // ✅ NOUVEAU : Écouter la notification de mise à jour
                .onReceive(NotificationCenter.default.publisher(for: Notification.Name("UpdateAvailable"))) { notification in
                    if let version = notification.object as? String {
                        print("🎯 Notification UpdateAvailable reçue - Version: \(version)")
                        newVersion = version
                        showUpdateAlert = true
                    }
                }
                // ✅ NOUVEAU : Alerte de mise à jour
                .alert("🆕 Mise à jour disponible", isPresented: $showUpdateAlert) {
                    Button("Mettre à jour") {
                        AppUpdateChecker.shared.openAppStore()
                    }
                    Button("Plus tard", role: .cancel) {
                        print("⏰ Mise à jour reportée")
                    }
                } message: {
                    if let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                        Text("""
                        Une nouvelle version de Planning Médecine est disponible !
                        
                        Version actuelle : \(currentVersion)
                        Nouvelle version : \(newVersion)
                        
                        Voulez-vous mettre à jour maintenant ?
                        """)
                    }
                }
        }
        // ✅ UNIQUE POINT DE DÉTECTION : onChange de scenePhase
        .onChange(of: scenePhase) { newPhase in
            handleScenePhaseChange(newPhase)
        }
    }
    
    // ✅ NOUVELLE MÉTHODE : Vérifier les mises à jour au lancement
    private func checkForUpdatesOnLaunch() {
        print("🔍 Vérification des mises à jour au lancement...")
        
        AppUpdateChecker.shared.checkForUpdatesInBackground()
    }
    
    // ✅ MÉTHODE UNIQUE pour gérer les changements de phase de l'app
    private func handleScenePhaseChange(_ newPhase: ScenePhase) {
        switch newPhase {
        case .active:
            print("🔋 App devient active")
            
            // ✅ Vérifications des révisions (code existant)
            RevisionManager().checkAndScheduleOverdueNotifications()
            RevisionManager().checkAndShowNotifications()
            
            // ✅ Vérifier si l'utilisateur n'a PAS acheté la suppression des pubs
            if !purchaseManager.hasRemovedAds {
                // ✅ Vérifier si on doit afficher l'interstitiel (toutes les 2 fois)
                if StartupAdManager.shared.shouldShowAdOnActive() {
                    print("📺 Affichage interstitiel au retour actif")
                    
                    // ✅ Délai de 0.5 seconde pour laisser l'UI se charger
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        appDelegate.showInterstitialIfNeeded()
                    }
                } else {
                    // ✅ Debug : afficher le compteur actuel
                    print(StartupAdManager.shared.getDebugInfo())
                }
            } else {
                print("✅ Pas de pub - L'utilisateur a acheté la suppression des pubs")
            }
            
            // ✅ NOUVEAU : Vérifier les mises à jour quand l'app redevient active
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                AppUpdateChecker.shared.checkForUpdatesInBackground()
            }
            
        case .background:
            print("💤 App en arrière-plan")
            
        case .inactive:
            print("⏸️ App inactive")
            
        @unknown default:
            break
        }
    }
    
    // Fonction pour gérer les achats de l'app
    private func checkEarlyAdopterStatus() {
        let earlyAdopterKey = "isEarlyAdopter"
        let adMobIntegrationKey = "adMobIntegrationDate"
        
        // Se è la prima volta che l'app viene aperta dopo l'aggiornamento con AdMob
        if UserDefaults.standard.object(forKey: adMobIntegrationKey) == nil {
            // Salva la data di integrazione AdMob
            UserDefaults.standard.set(Date(), forKey: adMobIntegrationKey)
            
            // Verifica se l'utente ha già dei dati nell'app (quindi era un utente esistente)
            let revisionManager = RevisionManager()
            
            // Se ha già soggetti ou sessioni, è un early adopter
            if !revisionManager.subjects.isEmpty || !revisionManager.sessions.isEmpty {
                UserDefaults.standard.set(true, forKey: earlyAdopterKey)
                
                // Concedi la rimozione pubblicità gratuitamente
                PurchaseManager.shared.grantAdFreeForEarlyAdopters()
                
                print("✅ Early adopter riconosciuto - Ads rimossi gratuitement")
            }
        }
        
        // Se è già stato identificato comme early adopter in passato
        if UserDefaults.standard.bool(forKey: earlyAdopterKey) {
            PurchaseManager.shared.grantAdFreeForEarlyAdopters()
        }
    }
}
