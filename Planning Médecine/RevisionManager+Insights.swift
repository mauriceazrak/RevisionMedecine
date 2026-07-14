//
//  RevisionManager+Insights.swift
//  Planning Médecine
//
//  Indicateurs dérivés des sessions existantes (streak, progression, rappels).
//  Aucune donnée nouvelle n'est stockée : tout est calculé à partir de
//  `subjects` et `sessions`. Utilisé par l'accueil iPad et les stats.
//

import Foundation

extension RevisionManager {

    // MARK: - Série de révision (streak)

    /// Jours consécutifs avec au moins une session validée.
    /// La série reste « active » si la dernière journée validée est aujourd'hui ou hier.
    var currentStreak: Int {
        let calendar = Calendar.current
        let activeDays = Set(
            sessions.filter { $0.completed }
                .map { calendar.startOfDay(for: $0.scheduledDate) }
        ).sorted()

        guard let lastDay = activeDays.last else { return 0 }

        let today = calendar.startOfDay(for: Date())
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }
        guard lastDay >= yesterday else { return 0 }

        var streak = 1
        var index = activeDays.count - 1
        while index > 0 {
            let diff = calendar.dateComponents([.day], from: activeDays[index - 1], to: activeDays[index]).day ?? 0
            if diff == 1 {
                streak += 1
                index -= 1
            } else {
                break
            }
        }
        return streak
    }

    /// Activité de la semaine en cours, du lundi au dimanche.
    /// `true` = au moins une session validée ce jour-là.
    var weekActivity: [Bool] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2 // Lundi

        let today = calendar.startOfDay(for: Date())
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start else {
            return Array(repeating: false, count: 7)
        }

        let activeDays = Set(
            sessions.filter { $0.completed }
                .map { calendar.startOfDay(for: $0.scheduledDate) }
        )

        return (0..<7).map { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else { return false }
            return activeDays.contains(day)
        }
    }

    // MARK: - Progression par cours

    /// Avancement d'un cours dans la méthode des J : sessions validées sur total planifié.
    /// Remplace la notion de « chapitres » : ici une étape = une révision (J1, J7, J30…).
    func progress(for subject: Subject) -> (done: Int, total: Int) {
        let subjectSessions = sessions.filter { $0.subjectId == subject.id }
        let done = subjectSessions.filter { $0.completed }.count
        return (done, subjectSessions.count)
    }

    /// Progression d'un cours entre 0 et 1.
    func progressRatio(for subject: Subject) -> Double {
        let progress = progress(for: subject)
        guard progress.total > 0 else { return 0 }
        return Double(progress.done) / Double(progress.total)
    }

    // MARK: - Progression de la semaine (accueil)

    /// Révisions planifiées sur la semaine en cours, du lundi au dimanche.
    var weekSessions: [RevisionSession] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2 // Lundi

        let today = calendar.startOfDay(for: Date())
        guard let week = calendar.dateInterval(of: .weekOfYear, for: today) else { return [] }

        return sessions.filter { week.contains($0.scheduledDate) }
    }

    /// Révisions faites / à faire cette semaine.
    var weekProgress: (done: Int, total: Int) {
        let week = weekSessions
        return (week.filter { $0.completed }.count, week.count)
    }

    /// Avancement de la semaine, entre 0 et 1.
    /// `nil` quand aucune révision n'était prévue : afficher 0 % laisserait croire
    /// à un échec alors qu'il n'y avait rien à faire.
    var weekProgressRatio: Double? {
        let progress = weekProgress
        guard progress.total > 0 else { return nil }
        return Double(progress.done) / Double(progress.total)
    }

    // MARK: - Assiduité globale (statistiques)

    /// Révisions validées rapportées à celles déjà échues, tous cours confondus.
    /// On ignore volontairement les révisions à venir : sinon un cours créé hier
    /// plafonnerait à 20 % (J1 sur J1/J7/J30/J90/J365) alors qu'il est à jour.
    var upToDateRatio: Double? {
        let today = Calendar.current.startOfDay(for: Date())
        let due = sessions.filter { Calendar.current.startOfDay(for: $0.scheduledDate) <= today }

        guard !due.isEmpty else { return nil }
        return Double(due.filter { $0.completed }.count) / Double(due.count)
    }

    // MARK: - Progression hebdomadaire (graphique)

    /// Nombre de sessions validées pour chaque jour de la semaine en cours (lundi → dimanche).
    var weeklyCompletionCounts: [Int] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2 // Lundi

        let today = calendar.startOfDay(for: Date())
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start else {
            return Array(repeating: 0, count: 7)
        }

        let completedDays = sessions.filter { $0.completed }
            .map { calendar.startOfDay(for: $0.scheduledDate) }

        return (0..<7).map { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else { return 0 }
            return completedDays.filter { $0 == day }.count
        }
    }

    // MARK: - Rappels du jour

    /// Sessions à réviser aujourd'hui (ou en retard), triées par date planifiée.
    /// Alimente la carte « Rappels du jour ».
    func todaysReminders(limit: Int = 4) -> [RevisionSession] {
        Array(
            getTodaysSessions()
                .sorted { $0.scheduledDate < $1.scheduledDate }
                .prefix(limit)
        )
    }

    /// Cours associé à une session, s'il existe encore.
    func subject(for session: RevisionSession) -> Subject? {
        subjects.first { $0.id == session.subjectId }
    }
}
