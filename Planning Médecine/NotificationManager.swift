import Foundation
import UserNotifications
import SwiftUI

// MARK: - Notification Manager
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    @Published var isAuthorized = false
    @Published var notificationsEnabled = true
    
    private init() {
        checkAuthorizationStatus()
        loadNotificationSettings()
    }
    
    // MARK: - Permission Management
    
    /// Demande l'autorisation pour les notifications
    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .badge, .sound]
            )
            
            await MainActor.run {
                self.isAuthorized = granted
            }
            
            if granted {
                await registerForRemoteNotifications()
            }
            
            return granted
        } catch {
            print("❌ Notification permission error: \(error)")
            return false
        }
    }
    
    /// Vérifie le statut actuel des autorisations
    private func checkAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
    
    /// Enregistre pour les notifications distantes (optionnel)
    private func registerForRemoteNotifications() async {
        await MainActor.run {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
    
    // MARK: - Settings Management
    
    /// Sauvegarde les préférences utilisateur
    private func saveNotificationSettings() {
        UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled")
    }
    
    /// Charge les préférences utilisateur
    private func loadNotificationSettings() {
        notificationsEnabled = UserDefaults.standard.bool(forKey: "notificationsEnabled")
    }
    
    /// Active/Désactive les notifications
    func toggleNotifications() {
        notificationsEnabled.toggle()
        saveNotificationSettings()
        
        if !notificationsEnabled {
            cancelAllNotifications()
        }
    }
    
    // MARK: - Notification Scheduling
    
    /// Programme une notification pour cours en retard
    func scheduleOverdueNotification(for sessions: [RevisionSession], revisionManager: RevisionManager) {
        guard notificationsEnabled && isAuthorized else { return }
        
        // Annule les notifications existantes de ce type
        cancelNotifications(withIdentifier: "overdue_sessions")
        
        guard !sessions.isEmpty else { return }
        
        let content = UNMutableNotificationContent()
        content.title = L("notification.overdue.title")
        
        if sessions.count == 1 {
            if let subject = revisionManager.subjects.first(where: { $0.id == sessions[0].subjectId }) {
                content.body = String(format: L("notification.overdue.single"), subject.name)
            } else {
                content.body = L("notification.overdue.single_unknown")
            }
        } else {
            content.body = String(format: L("notification.overdue.multiple"), sessions.count)
        }
        
        content.badge = NSNumber(value: sessions.count)
        content.sound = .default
        content.categoryIdentifier = "OVERDUE_SESSIONS"
        
        // Programmer pour dans 1 minute (test) ou le matin suivant
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "overdue_sessions",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule notification: \(error)")
            } else {
                print("✅ Scheduled overdue notification for \(sessions.count) sessions")
            }
        }
    }
    
    /// Programme une notification quotidienne pour rappeler les révisions
    func scheduleDailyReminder() {
        guard notificationsEnabled && isAuthorized else { return }
        
        cancelNotifications(withIdentifier: "daily_reminder")
        
        let content = UNMutableNotificationContent()
        content.title = L("notification.daily.title")
        content.body = L("notification.daily.body")
        content.sound = .default
        content.categoryIdentifier = "DAILY_REMINDER"
        
        // Tous les jours à 9h00
        var dateComponents = DateComponents()
        dateComponents.hour = 9
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: true
        )
        
        let request = UNNotificationRequest(
            identifier: "daily_reminder",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule daily reminder: \(error)")
            } else {
                print("✅ Scheduled daily reminder")
            }
        }
    }
    
    /// Programme une notification pour une session spécifique
    func scheduleSessionReminder(for session: RevisionSession, subject: Subject, minutesBefore: Int = 60) {
        guard notificationsEnabled && isAuthorized else { return }
        
        let content = UNMutableNotificationContent()
        content.title = L("notification.session.title")
        content.body = String(format: L("notification.session.body"), subject.name)
        content.sound = .default
        content.categoryIdentifier = "SESSION_REMINDER"
        
        // Calculer la date de notification (X minutes avant la session)
        let notificationDate = Calendar.current.date(
            byAdding: .minute,
            value: -minutesBefore,
            to: session.scheduledDate
        ) ?? session.scheduledDate
        
        // Seulement si la date est dans le futur
        guard notificationDate > Date() else { return }
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: notificationDate),
            repeats: false
        )
        
        let identifier = "session_\(session.id.uuidString)"
        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule session reminder: \(error)")
            } else {
                print("✅ Scheduled session reminder for \(subject.name)")
            }
        }
    }
    
    // MARK: - Notification Management
    
    /// Annule toutes les notifications
    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        UIApplication.shared.applicationIconBadgeNumber = 0
    }
    
    /// Annule les notifications avec un identifiant spécifique
    func cancelNotifications(withIdentifier identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
    
    /// Annule la notification d'une session spécifique
    func cancelSessionNotification(for sessionId: UUID) {
        let identifier = "session_\(sessionId.uuidString)"
        cancelNotifications(withIdentifier: identifier)
    }
    
    // MARK: - Badge Management
    
    /// Met à jour le badge de l'app avec le nombre de sessions en retard
    func updateAppBadge(overdueCount: Int) {
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = overdueCount
        }
    }
}