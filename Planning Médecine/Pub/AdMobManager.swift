import Foundation
import GoogleMobileAds
import SwiftUI
import AppTrackingTransparency  // ✅ NOUVEAU

class AdMobManager: NSObject, ObservableObject {
    // Variable pour contenir l'instance (Initialisation paresseuse garantie)
    private static var _instance: AdMobManager?
    
    // Accès au Singleton : se créé uniquement au premier appel
    static var shared: AdMobManager {
        if _instance == nil {
            _instance = AdMobManager()
        }
        return _instance!
    }
    
    @Published var isAdLoaded = false
    @Published var isStartupInterstitialReady = false
    @Published var isInterstitialReady = false
    @Published var isRewardedReady = false   // ✅ NOUVEAU - pub récompensée
    @Published var isInitialized = false  // ✅ NOUVEAU

    // Blocs AdMob de production (compte éditeur 5843765497544811).
    // Le SDK force de toute façon des pubs de test sur simulateur.

    /// Source unique du bloc bannière : `ConditionalBannerView` s'y réfère.
    /// Deux copies de cet identifiant existaient, et seule celle de la vue
    /// servait — de quoi diffuser sur le mauvais bloc après une modification.
    static let bannerAdUnitID = "ca-app-pub-5843765497544811/4282283566"

    private let interstitialAdUnitID = "ca-app-pub-5843765497544811/2969201895"
    // Bloc Rewarded « Débloquer contenu » (AdMob)
    private let rewardedAdUnitID = "ca-app-pub-5843765497544811/4334213822"

    private var interstitialAd: InterstitialAd?
    private var startupInterstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    
    // Constructeur privé pour forcer l'utilisation de AdMobManager.shared
    private override init() {
        super.init()
    }
    
    // ✅ MODIFIÉ - Initialise AdMob SEULEMENT si ATT est OK
    func initialize(withTracking: Bool = false) {
        guard !isInitialized else {
            print("⚠️ AdMob déjà initialisé")
            return
        }
        
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("🎯 INITIALISATION ADMOB")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("📊 Tracking autorisé : \(withTracking)")
        
        // ✅ Configuration selon le statut ATT
        if !withTracking {
            print("🔒 Mode limité : Pubs contextuelles uniquement")
            // Configurer AdMob pour ne pas utiliser l'IDFA
            let extras = Extras()
            extras.additionalParameters = ["npa": "1"]  // Non-Personalized Ads
        }
        
        MobileAds.shared.start { [weak self] status in
            print("✅ AdMob initialisé: \(status)")
            self?.isInitialized = true
            
            // Charger les pubs après initialisation
            self?.loadInterstitialAd()
            self?.loadStartupInterstitial()
            self?.loadRewardedAd()
        }
        
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")
    }
    
    // ✅ NOUVEAU - Vérifier si on peut initialiser
    func canInitialize() -> Bool {
        // Ne pas initialiser si déjà fait
        if isInitialized {
            return false
        }
        
        // Ne pas initialiser si utilisateur premium
        if !shouldShowAds() {
            print("ℹ️ Utilisateur premium - Pas d'initialisation AdMob")
            return false
        }
        
        return true
    }
    
    // NOUVEAU - Charge l'interstitiel de démarrage
    func loadStartupInterstitial() {
        guard shouldShowAds(), isInitialized else {
            print("⏭️ Skip chargement pub démarrage (premium ou pas initialisé)")
            return
        }
        
        print("📱 Chargement interstitiel de démarrage...")
        let request = Request()
        InterstitialAd.load(
            with: interstitialAdUnitID,
            request: request
        ) { [weak self] ad, error in
            if let error = error {
                print("❌ Erreur chargement interstitiel de démarrage: \(error.localizedDescription)")
                // Retry après 3 secondes si échec
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    self?.loadStartupInterstitial()
                }
                return
            }
            self?.startupInterstitialAd = ad
            self?.startupInterstitialAd?.fullScreenContentDelegate = self
            self?.isStartupInterstitialReady = true
            print("✅ Interstitiel de démarrage prêt!")
        }
    }
    
    // NOUVEAU - Affiche l'interstitiel de démarrage
    func showStartupInterstitial(from viewController: UIViewController) {
        guard shouldShowAds(), !RewardsManager.shared.isAdFreeActive,
              let ad = startupInterstitialAd, isStartupInterstitialReady else {
            print("⚠️ Pub de démarrage non affichée (pas prête, premium, ou 24 h sans pub actif)")
            return
        }
        
        print("🎬 Affichage pub de démarrage...")
        ad.present(from: viewController)
        // On ne recharge pas automatiquement l'ad de démarrage
        startupInterstitialAd = nil
        isStartupInterstitialReady = false
    }
    
    // Vérifie si on doit montrer les annonces
    func shouldShowAds() -> Bool {
        return !PurchaseManager.shared.hasRemovedAds
    }
    
    // Charge une publicité interstitielle
    func loadInterstitialAd() {
        guard shouldShowAds(), isInitialized else {
            print("⏭️ Skip chargement pub (premium ou pas initialisé)")
            return
        }
        
        print("📱 Chargement interstitiel standard...")
        let request = Request()
        InterstitialAd.load(
            with: interstitialAdUnitID,
            request: request
        ) { [weak self] ad, error in
            if let error = error {
                print("❌ Erreur chargement interstitiel: \(error.localizedDescription)")
                // Tenter un nouveau chargement après un court délai
                DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                    self?.loadInterstitialAd()
                }
                return
            }
            self?.interstitialAd = ad
            self?.interstitialAd?.fullScreenContentDelegate = self
            self?.isAdLoaded = true
            self?.isInterstitialReady = true  // ✅ FIX
            print("✅ Interstitiel standard prêt!")
        }
    }
    
    // Affiche la publicité interstitielle
    func showInterstitialAd(from viewController: UIViewController) {
        guard shouldShowAds(), !RewardsManager.shared.isAdFreeActive,
              let interstitialAd = interstitialAd, isInterstitialReady else {
            print("⚠️ Pub standard non affichée (pas prête, premium, ou 24 h sans pub actif)")
            return
        }
        
        print("🎬 Affichage pub standard...")
        interstitialAd.present(from: viewController)
    }
    
    // MARK: - Pub récompensée (Rewarded)

    /// Charge une publicité récompensée (débloque des fonctions en échange d'un visionnage).
    func loadRewardedAd() {
        guard shouldShowAds(), isInitialized else {
            print("⏭️ Skip chargement rewarded (premium ou pas initialisé)")
            return
        }

        print("🎁 Chargement pub récompensée...")
        let request = Request()
        RewardedAd.load(
            with: rewardedAdUnitID,
            request: request
        ) { [weak self] ad, error in
            if let error = error {
                print("❌ Erreur chargement rewarded: \(error.localizedDescription)")
                DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                    self?.loadRewardedAd()
                }
                return
            }
            self?.rewardedAd = ad
            self?.rewardedAd?.fullScreenContentDelegate = self
            self?.isRewardedReady = true
            print("✅ Pub récompensée prête!")
        }
    }

    /// Affiche la pub récompensée. `onReward` est appelé UNIQUEMENT si l'utilisateur
    /// regarde la pub jusqu'au bout. Renvoie false si aucune pub n'est prête.
    @discardableResult
    func showRewardedAd(from viewController: UIViewController,
                        onReward: @escaping () -> Void) -> Bool {
        guard let ad = rewardedAd, isRewardedReady else {
            print("⚠️ Pub récompensée pas prête")
            return false
        }

        isRewardedReady = false
        print("🎬 Affichage pub récompensée...")
        ad.present(from: viewController) {
            print("🎁 Récompense obtenue par l'utilisateur")
            onReward()
        }
        return true
    }

    // ✅ NOUVEAU - Reset (utile après achat)
    func resetAds() {
        print("🧹 Reset des publicités")
        interstitialAd = nil
        startupInterstitialAd = nil
        rewardedAd = nil
        isAdLoaded = false
        isStartupInterstitialReady = false
        isInterstitialReady = false
        isRewardedReady = false
    }
}

// MARK: - FullScreenContentDelegate
extension AdMobManager: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        print("✅ Pub fermée par l'utilisateur")
        
        // Déterminer quel type d'ad a été fermée
        if ad === startupInterstitialAd {
            // C'était la pub de démarrage
            startupInterstitialAd = nil
            isStartupInterstitialReady = false
            print("🔄 Interstitiel de démarrage fermé - sera rechargé au prochain lancement")
        } else if ad === rewardedAd {
            // C'était la pub récompensée : on la recharge pour la prochaine fois
            rewardedAd = nil
            isRewardedReady = false
            loadRewardedAd()
        } else {
            // C'était la pub normale
            interstitialAd = nil
            isInterstitialReady = false
            isAdLoaded = false  // ✅ FIX
            
            // Recharger après un DÉLAI pour éviter le spam
            DispatchQueue.main.asyncAfter(deadline: .now() + 30.0) { // 30 secondes !
                self.loadInterstitialAd()
            }
        }
    }
    
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        print("❌ Erreur présentation publicité: \(error.localizedDescription)")
        
        // Déterminer quel type d'ad a échoué
        if ad === startupInterstitialAd {
            startupInterstitialAd = nil
            isStartupInterstitialReady = false
            // Retry pour la pub de démarrage
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                self.loadStartupInterstitial()
            }
        } else if ad === rewardedAd {
            rewardedAd = nil
            isRewardedReady = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                self.loadRewardedAd()
            }
        } else {
            interstitialAd = nil
            isInterstitialReady = false
            isAdLoaded = false  // ✅ FIX
            // Recharger après un délai plus long
            DispatchQueue.main.asyncAfter(deadline: .now() + 60.0) {
                self.loadInterstitialAd()
            }
        }
    }
}

// MARK: - Banner SwiftUI View
struct AdMobBannerView: UIViewRepresentable {
    let adUnitID: String

    /// Sans ceci, SwiftUI adopte la taille intrinsèque de la vue AdMob. Une
    /// bannière chargée en paysage garde sa largeur, et impose ensuite cette
    /// largeur à toute la pile une fois revenu en portrait : le contenu déborde
    /// de l'écran et le rail latéral disparaît. On force la largeur proposée.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: BannerView, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? uiView.frame.width, height: 50)
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        
        // Obtenir le rootViewController (iOS 15+)
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        
        if let rootViewController = window?.rootViewController {
            banner.rootViewController = rootViewController
        } else {
            print("⚠️ Impossible d'obtenir la fenêtre clé pour le rootViewController de la bannière.")
        }
        
        banner.load(Request())
        return banner
    }
    
    func updateUIView(_ uiView: BannerView, context: Context) {}
}

// MARK: - Vue Banner avec contrôle d'achat
struct ConditionalBannerView: View {
    @ObservedObject var purchaseManager = PurchaseManager.shared
    @ObservedObject var adMobManager = AdMobManager.shared  // ✅ NOUVEAU
    @ObservedObject var rewardsManager = RewardsManager.shared  // ✅ 24 h sans pub

    var body: some View {
        // Masquée si premium, non initialisé, ou pendant la période « 24 h sans pub »
        if !purchaseManager.hasRemovedAds
            && adMobManager.isInitialized
            && !rewardsManager.isAdFreeActive {
            AdMobBannerView(adUnitID: AdMobManager.bannerAdUnitID)
                .frame(height: 50)
                .background(Color(.systemBackground))
        }
    }
}
