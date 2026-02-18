import UIKit
import GoogleMobileAds

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        // C'est le SEUL endroit où AdMob est initialisé
        AdMobManager.shared.initialize() 
        
        return true
    }
}