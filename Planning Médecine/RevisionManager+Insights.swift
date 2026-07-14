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

    /// Progression moyenne sur l'ensemble des cours, entre 0 et 1.
    var averageProgressRatio: Double {
        guard !subjects.isEmpty else { return 0 }
        let total = subjects.reduce(0.0) { $0 + progressRatio(for: $1) }
        return total / Double(subjects.count)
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
