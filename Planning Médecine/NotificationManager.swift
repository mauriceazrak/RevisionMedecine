//
//  NotificationManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 19/09/2025.
//


import Foundation
import UserNotifications
import SwiftUI

// MARK: - Notification Manager
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    @Published var isAuthorized = false
    @Published var notificationsEnabled = true

    /// Heure du rappel quotidien (par défaut 9:00), personnalisable par l'utilisateur.
    @Published var reminderHour = 9
    @Published var reminderMinute = 0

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

        // Heure du rappel : conserve 9:00 par défaut si jamais définie.
        if UserDefaults.standard.object(forKey: "reminderHour") != nil {
            reminderHour = UserDefaults.standard.integer(forKey: "reminderHour")
            reminderMinute = UserDefaults.standard.integer(forKey: "reminderMinute")
        }
    }

    /// Active/Désactive les notifications
    func toggleNotifications() {
        notificationsEnabled.toggle()
        saveNotificationSettings()

        if !notificationsEnabled {
            cancelAllNotifications()
        } else {
            scheduleDailyReminder()
        }
    }

    /// Met à jour l'heure du rappel quotidien et reprogramme la notification.
    func setReminderTime(hour: Int, minute: Int) {
        reminderHour = hour
        reminderMinute = minute
        UserDefaults.standard.set(hour, forKey: "reminderHour")
        UserDefaults.standard.set(minute, forKey: "reminderMinute")
        scheduleDailyReminder()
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

        // Tous les jours à l'heure choisie par l'utilisateur (9:00 par défaut)
        var dateComponents = DateComponents()
        dateComponents.hour = reminderHour
        dateComponents.minute = reminderMinute
        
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
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        
        // iOS 17+ : Utiliser setBadgeCount au lieu de applicationIconBadgeNumber
        if #available(iOS 17.0, *) {
            center.setBadgeCount(0) { error in
                if let error = error {
                    print("Erreur lors de la réinitialisation du badge: \(error.localizedDescription)")
                }
            }
        } else {
            UIApplication.shared.applicationIconBadgeNumber = 0
        }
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
            UNUserNotificationCenter.current().setBadgeCount(overdueCount)
        }
    }
}
// MARK: - Daily Notifications
extension NotificationManager {
    
    /// Programme les vérifications quotidiennes automatiques
    func scheduleDailyChecks(revisionManager: RevisionManager) {
        guard notificationsEnabled && isAuthorized else { return }
        
        // Annule les vérifications existantes
        cancelNotifications(withIdentifier: "daily_overdue_check")
        cancelNotifications(withIdentifier: "daily_today_check")
        
        // Vérification des retards - tous les jours à 9h00
        scheduleOverdueCheck()
        
        // Vérification des révisions du jour - tous les jours à 8h00
        scheduleTodayCheck()
    }
    
    /// Vérification quotidienne des révisions en retard (9h00)
    private func scheduleOverdueCheck() {
        let content = UNMutableNotificationContent()
        content.title = L("notification.check.overdue.title")
        content.body = L("notification.check.overdue.body")
        content.sound = .default
        content.categoryIdentifier = "OVERDUE_CHECK"
        content.userInfo = ["type": "overdue_check"]
        
        // Tous les jours à 9h00
        var dateComponents = DateComponents()
        dateComponents.hour = 9
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: true
        )
        
        let request = UNNotificationRequest(
            identifier: "daily_overdue_check",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule overdue check: \(error)")
            } else {
                print("✅ Scheduled daily overdue check at 9:00 AM")
            }
        }
    }
    
    /// Vérification quotidienne des révisions du jour (8h00)
    private func scheduleTodayCheck() {
        let content = UNMutableNotificationContent()
        content.title = L("notification.check.today.title")
        content.body = L("notification.check.today.body")
        content.sound = .default
        content.categoryIdentifier = "TODAY_CHECK"
        content.userInfo = ["type": "today_check"]
        
        // Tous les jours à 8h00
        var dateComponents = DateComponents()
        dateComponents.hour = 8
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: true
        )
        
        let request = UNNotificationRequest(
            identifier: "daily_today_check",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule today check: \(error)")
            } else {
                print("✅ Scheduled daily today check at 8:00 AM")
            }
        }
    }
    
    /// Programme une notification immédiate pour les révisions en retard
    func showOverdueNotification(sessions: [RevisionSession], revisionManager: RevisionManager) {
        guard notificationsEnabled && isAuthorized else { return }
        guard !sessions.isEmpty else { return }
        
        // Filtrer les sessions vraiment en retard (1+ jour)
        let reallyOverdueSessions = sessions.filter { session in
            let daysOverdue = revisionManager.getDaysOverdue(for: session)
            return daysOverdue >= 1
        }
        
        guard !reallyOverdueSessions.isEmpty else { return }
        
        let content = UNMutableNotificationContent()
        content.title = L("notification.overdue.alert.title")
        
        if reallyOverdueSessions.count == 1 {
            if let subject = revisionManager.subjects.first(where: { $0.id == reallyOverdueSessions[0].subjectId }) {
                let daysLate = revisionManager.getDaysOverdue(for: reallyOverdueSessions[0])
                content.body = String(format: L("notification.overdue.alert.single"), subject.name, daysLate)
            } else {
                content.body = L("notification.overdue.alert.single_unknown")
            }
        } else {
            content.body = String(format: L("notification.overdue.alert.multiple"), reallyOverdueSessions.count)
        }
        
        content.badge = NSNumber(value: reallyOverdueSessions.count)
        content.sound = .default
        content.categoryIdentifier = "OVERDUE_ALERT"
        
        // Notification immédiate
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "overdue_alert_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to show overdue notification: \(error)")
            } else {
                print("✅ Showed overdue notification for \(reallyOverdueSessions.count) sessions")
            }
        }
    }
    
    /// Programme une notification immédiate pour les révisions du jour
    func showTodayNotification(sessions: [RevisionSession], revisionManager: RevisionManager) {
        guard notificationsEnabled && isAuthorized else { return }
        guard !sessions.isEmpty else { return }
        
        let content = UNMutableNotificationContent()
        content.title = L("notification.today.alert.title")
        
        if sessions.count == 1 {
            if let subject = revisionManager.subjects.first(where: { $0.id == sessions[0].subjectId }) {
                content.body = String(format: L("notification.today.alert.single"), subject.name)
            } else {
                content.body = L("notification.today.alert.single_unknown")
            }
        } else {
            content.body = String(format: L("notification.today.alert.multiple"), sessions.count)
        }
        
        content.badge = NSNumber(value: sessions.count)
        content.sound = .default
        content.categoryIdentifier = "TODAY_ALERT"
        
        // Notification immédiate
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "today_alert_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to show today notification: \(error)")
            } else {
                print("✅ Showed today notification for \(sessions.count) sessions")
            }
        }
    }
}
