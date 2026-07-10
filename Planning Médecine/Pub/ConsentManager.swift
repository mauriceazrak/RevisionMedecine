import Foundation
import UIKit
import UserMessagingPlatform

/// Gère le consentement RGPD via l'UMP (User Messaging Platform) de Google.
/// À appeler AVANT l'ATT et l'initialisation d'AdMob : le formulaire de consentement
/// (obligatoire dans l'EEE/UK) doit être recueilli en premier. Un bon consentement
/// débloque les pubs personnalisées → eCPM nettement plus élevé.
final class ConsentManager {
    static let shared = ConsentManager()
    private init() {}

    /// Met à jour l'info de consentement, présente le formulaire si nécessaire,
    /// puis renvoie `canRequestAds` (true si l'on peut charger des pubs).
    func gatherConsent(from viewController: UIViewController? = nil,
                       completion: @escaping (_ canRequestAds: Bool) -> Void) {
        let parameters = RequestParameters()
        parameters.isTaggedForUnderAgeOfConsent = false

        // 🧪 Pour tester le formulaire depuis un appareil hors EEE, décommenter :
        // let debug = DebugSettings()
        // debug.geography = .EEA
        // debug.testDeviceIdentifiers = ["<TON_DEVICE_ID>"]
        // parameters.debugSettings = debug

        ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { [weak self] error in
            if let error {
                print("❌ UMP: échec mise à jour consentement: \(error.localizedDescription)")
                completion(ConsentInformation.shared.canRequestAds)
                return
            }

            let presenter = viewController ?? Self.topViewController()
            ConsentForm.loadAndPresentIfRequired(from: presenter) { formError in
                if let formError {
                    print("❌ UMP: échec formulaire consentement: \(formError.localizedDescription)")
                }
                let canRequest = ConsentInformation.shared.canRequestAds
                print("✅ UMP: consentement recueilli — canRequestAds = \(canRequest)")
                completion(canRequest)
            }
        }
    }

    /// Peut-on demander des pubs selon le statut de consentement actuel ?
    var canRequestAds: Bool { ConsentInformation.shared.canRequestAds }

    /// L'utilisateur peut-il rouvrir ses choix de confidentialité ? (à afficher dans Réglages)
    var isPrivacyOptionsRequired: Bool {
        ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    /// Rouvre le formulaire de confidentialité (bouton « Gérer la confidentialité »).
    func presentPrivacyOptions(from viewController: UIViewController,
                               completion: ((Error?) -> Void)? = nil) {
        ConsentForm.presentPrivacyOptionsForm(from: viewController) { error in
            completion?(error)
        }
    }

    // MARK: - Utilitaire

    static func topViewController(_ base: UIViewController? = nil) -> UIViewController? {
        let root = base ?? UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController

        if let nav = root as? UINavigationController {
            return topViewController(nav.visibleViewController)
        }
        if let tab = root as? UITabBarController {
            return topViewController(tab.selectedViewController)
        }
        if let presented = root?.presentedViewController {
            return topViewController(presented)
        }
        return root
    }
}
