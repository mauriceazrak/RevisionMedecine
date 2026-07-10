//
//  RewardsManager.swift
//  Planning Médecine
//
//  Gère les récompenses temporaires obtenues via pub récompensée :
//  - 24 h sans publicité
//  - déblocage 24 h des statistiques avancées
//

import Foundation

final class RewardsManager: ObservableObject {
    static let shared = RewardsManager()

    @Published private(set) var adFreeUntil: Date?
    @Published private(set) var statsUnlockedUntil: Date?

    private let adFreeKey = "rewardAdFreeUntil"
    private let statsKey = "rewardStatsUnlockedUntil"
    private let duration: TimeInterval = 24 * 3600  // 24 heures

    private init() {
        adFreeUntil = UserDefaults.standard.object(forKey: adFreeKey) as? Date
        statsUnlockedUntil = UserDefaults.standard.object(forKey: statsKey) as? Date
    }

    // MARK: - 24 h sans publicité

    var isAdFreeActive: Bool { (adFreeUntil ?? .distantPast) > Date() }

    func grantAdFree24h() {
        adFreeUntil = Date().addingTimeInterval(duration)
        UserDefaults.standard.set(adFreeUntil, forKey: adFreeKey)
    }

    // MARK: - Statistiques avancées (24 h)

    /// Débloquées si l'utilisateur est premium (sans pub) ou a regardé une pub récemment.
    var isStatsUnlocked: Bool {
        if PurchaseManager.shared.hasRemovedAds { return true }
        return (statsUnlockedUntil ?? .distantPast) > Date()
    }

    func grantStats24h() {
        statsUnlockedUntil = Date().addingTimeInterval(duration)
        UserDefaults.standard.set(statsUnlockedUntil, forKey: statsKey)
    }

    // MARK: - Debug

    /// Réinitialise toutes les récompenses temporaires (pour tester les déblocages).
    func resetAllRewards() {
        adFreeUntil = nil
        statsUnlockedUntil = nil
        UserDefaults.standard.removeObject(forKey: adFreeKey)
        UserDefaults.standard.removeObject(forKey: statsKey)
    }

    // MARK: - Utilitaire d'affichage

    /// Temps restant formaté (ex. « 23 h 12 min »), ou nil si expiré/inactif.
    func remaining(_ until: Date?) -> String? {
        guard let until, until > Date() else { return nil }
        let interval = Int(until.timeIntervalSinceNow)
        let hours = interval / 3600
        let minutes = (interval % 3600) / 60
        return hours > 0 ? "\(hours) h \(minutes) min" : "\(minutes) min"
    }
}
