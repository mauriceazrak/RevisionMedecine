//
//  PadTodayView.swift
//  Planning Médecine
//
//  Accueil iPad. Reprend la mise en page large (grille de révisions,
//  progression, rappels, cours en cours) tout en réutilisant les mêmes
//  actions que l'accueil iPhone : validation de session, timer, ajout de cours.
//

import SwiftUI

struct PadTodayView: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var revisionManager: RevisionManager

    @State private var showTimer = false
    @State private var timerSubject: Subject?
    @State private var completionSession: RevisionSession?
    @State private var showingAddSubject = false

    private var todaysSessions: [RevisionSession] {
        revisionManager.getTodaysSessions()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PadTheme.sectionSpacing) {
                header

                sessionsSection

                HStack(alignment: .top, spacing: PadTheme.gutter) {
                    PadProgressCard()
                        .frame(maxWidth: .infinity)

                    PadRemindersCard(onSeePlanning: { selectedTab = 1 })
                        .frame(width: 300)
                }

                continueLearningSection
            }
            .frame(maxWidth: PadTheme.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.horizontal, PadTheme.pageMargin)
            .padding(.vertical, PadTheme.pageMargin)
        }
        .sheet(isPresented: $showTimer) {
            RevisionTimerView(subject: timerSubject)
        }
        .sheet(item: $completionSession) { session in
            ModernCompletionView(session: session)
                .environmentObject(revisionManager)
        }
        .sheet(isPresented: $showingAddSubject) {
            ModernAddSubjectView()
                .environmentObject(revisionManager)
        }
    }

    // MARK: - En-tête

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Text(L("today.greeting"))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    HelpButton(tip: .todayOverview, size: 22)
                }

                // Clé propre à l'iPad : `today.subtitle` vaut « Vos révisions du jour »
                // et ferait doublon avec le titre de la section juste en dessous.
                Text(L("pad.today.greeting_subtitle"))
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Spacer()

            PadStreakCard()
        }
    }

    // MARK: - Révisions du jour

    private var sessionsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("pad.today.sessions_title"))
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)

            if todaysSessions.isEmpty {
                PadAllDoneCard(onFreeTimer: startFreeTimer)
            } else {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: PadTheme.gutter), count: 3),
                    spacing: PadTheme.gutter
                ) {
                    ForEach(todaysSessions) { session in
                        PadSessionCard(
                            session: session,
                            onRevise: { completionSession = session },
                            onTimer: { startTimer(for: session) }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Continuez votre apprentissage

    private var continueLearningSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("pad.today.continue_title"))
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: PadTheme.gutter), count: 4),
                spacing: PadTheme.gutter
            ) {
                ForEach(activeSubjects) { subject in
                    PadSubjectTile(subject: subject)
                }

                PadAddSubjectTile { showingAddSubject = true }
            }
        }
    }

    /// Cours non terminés, les moins avancés en premier : ce sont ceux à reprendre.
    private var activeSubjects: [Subject] {
        revisionManager.subjects
            .filter { !$0.isCompleted }
            .sorted { revisionManager.progressRatio(for: $0) > revisionManager.progressRatio(for: $1) }
            .prefix(3)
            .map { $0 }
    }

    // MARK: - Actions

    private func startFreeTimer() {
        timerSubject = nil
        showTimer = true
    }

    private func startTimer(for session: RevisionSession) {
        timerSubject = revisionManager.subject(for: session)
        showTimer = true
    }
}

// MARK: - Carte série (streak)

struct PadStreakCard: View {
    @EnvironmentObject var revisionManager: RevisionManager

    /// Initiales des jours, localisées, commençant au lundi.
    private var weekdayInitials: [String] {
        let symbols = Calendar.current.veryShortWeekdaySymbols // dimanche en premier
        guard symbols.count == 7 else { return [] }
        return Array(symbols[1...6]) + [symbols[0]]
    }

    var body: some View {
        PadCard(padding: 16) {
            HStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.orange)

                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(revisionManager.currentStreak)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text(L("pad.today.streak_days"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    ForEach(Array(weekdayInitials.enumerated()), id: \.offset) { index, initial in
                        VStack(spacing: 6) {
                            Text(initial.uppercased())
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)

                            Circle()
                                .fill(isActive(index) ? Color.orange : Color.secondary.opacity(0.2))
                                .frame(width: 7, height: 7)
                        }
                    }
                }
            }
        }
        .fixedSize()
    }

    private func isActive(_ index: Int) -> Bool {
        let activity = revisionManager.weekActivity
        guard activity.indices.contains(index) else { return false }
        return activity[index]
    }
}

// MARK: - Carte d'une révision du jour

struct PadSessionCard: View {
    let session: RevisionSession
    let onRevise: () -> Void
    let onTimer: () -> Void

    @EnvironmentObject var revisionManager: RevisionManager

    private var subject: Subject? {
        revisionManager.subject(for: session)
    }

    private var accent: Color {
        SubjectStyle.color(for: subject?.category ?? "")
    }

    private var progress: (done: Int, total: Int) {
        guard let subject else { return (0, 0) }
        return revisionManager.progress(for: subject)
    }

    var body: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: SubjectStyle.icon(for: subject?.category ?? ""))
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(accent)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(accent.opacity(0.12))
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(subject?.name ?? L("common.unknown_subject"))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .lineLimit(1)

                        Text("\(subject?.estimatedDuration ?? 0) \(L("common.minutes"))")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 0)

                    Text("J+\(session.jDay)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(accent.opacity(0.12)))
                }

                VStack(alignment: .leading, spacing: 6) {
                    PadProgressBar(
                        ratio: progress.total > 0 ? Double(progress.done) / Double(progress.total) : 0,
                        color: accent
                    )

                    Text(String(format: L("pad.today.revisions_count"), progress.done, progress.total))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(accent)
                }

                HStack(spacing: 8) {
                    Button(action: onRevise) {
                        Text(L("today.revise_button"))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(action: onTimer) {
                        Image(systemName: "timer")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(accent)
                            .frame(width: 40, height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(accent.opacity(0.12))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L("pad.timer.free"))
                }
            }
        }
    }
}

// MARK: - État « tout est révisé »

struct PadAllDoneCard: View {
    let onFreeTimer: () -> Void

    var body: some View {
        PadCard(padding: 32) {
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(ModernDesign.Colors.success)

                Text(L("today.all_done"))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)

                Text(L("today.all_done.subtitle"))
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Button(action: onFreeTimer) {
                    HStack(spacing: 8) {
                        Image(systemName: "timer")
                        Text(L("pad.timer.free"))
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Carte progression

struct PadProgressCard: View {
    @EnvironmentObject var revisionManager: RevisionManager

    private var weekdayInitials: [String] {
        let symbols = Calendar.current.shortWeekdaySymbols
        guard symbols.count == 7 else { return [] }
        return Array(symbols[1...6]) + [symbols[0]]
    }

    var body: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("pad.today.progress_title"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                HStack(alignment: .center, spacing: 20) {
                    VStack(spacing: 8) {
                        PadWeeklyChart(values: revisionManager.weeklyCompletionCounts)
                            .frame(height: 110)

                        HStack(spacing: 0) {
                            ForEach(Array(weekdayInitials.enumerated()), id: \.offset) { _, initial in
                                Text(initial)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }

                    VStack(spacing: 2) {
                        Text("\(Int((revisionManager.averageProgressRatio * 100).rounded()))%")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(PadTheme.accent)

                        Text(L("pad.today.average_progress"))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(width: 90)
                }
            }
        }
    }
}

/// Courbe des sessions validées sur la semaine en cours.
struct PadWeeklyChart: View {
    let values: [Int]

    var body: some View {
        GeometryReader { geo in
            let maxValue = max(values.max() ?? 0, 1)
            let points = pointsIn(size: geo.size, maxValue: maxValue)

            ZStack {
                if points.count > 1 {
                    area(points, height: geo.size.height)
                        .fill(
                            LinearGradient(
                                colors: [PadTheme.accent.opacity(0.18), PadTheme.accent.opacity(0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    curve(points)
                        .stroke(PadTheme.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                    // Repère sur le dernier jour.
                    if let last = points.last {
                        Circle()
                            .fill(PadTheme.accent)
                            .frame(width: 8, height: 8)
                            .overlay(Circle().stroke(PadTheme.card, lineWidth: 2))
                            .position(last)
                    }
                }
            }
        }
    }

    /// Même courbe, refermée sur la ligne de base pour le remplissage.
    private func area(_ points: [CGPoint], height: CGFloat) -> Path {
        var path = curve(points)
        guard let first = points.first, let last = points.last else { return path }
        path.addLine(to: CGPoint(x: last.x, y: height))
        path.addLine(to: CGPoint(x: first.x, y: height))
        path.closeSubpath()
        return path
    }

    private func pointsIn(size: CGSize, maxValue: Int) -> [CGPoint] {
        guard values.count > 1 else { return [] }
        let stepX = size.width / CGFloat(values.count - 1)

        return values.enumerated().map { index, value in
            let ratio = CGFloat(value) / CGFloat(maxValue)
            return CGPoint(
                x: CGFloat(index) * stepX,
                y: size.height - (ratio * size.height * 0.85) - size.height * 0.075
            )
        }
    }

    /// Courbe lissée par des splines de Catmull-Rom simplifiées.
    private func curve(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)

        for index in 1..<points.count {
            let previous = points[index - 1]
            let current = points[index]
            let midX = (previous.x + current.x) / 2

            path.addCurve(
                to: current,
                control1: CGPoint(x: midX, y: previous.y),
                control2: CGPoint(x: midX, y: current.y)
            )
        }
        return path
    }
}

// MARK: - Carte rappels du jour

struct PadRemindersCard: View {
    let onSeePlanning: () -> Void

    @EnvironmentObject var revisionManager: RevisionManager

    private var reminders: [RevisionSession] {
        revisionManager.todaysReminders()
    }

    var body: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(L("pad.today.reminders_title"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                if reminders.isEmpty {
                    Text(L("pad.today.no_reminders"))
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                } else {
                    VStack(spacing: 12) {
                        ForEach(reminders) { session in
                            reminderRow(session)
                        }
                    }
                }

                Divider()

                Button(action: onSeePlanning) {
                    HStack {
                        Text(L("pad.today.see_planning"))
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(PadTheme.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func reminderRow(_ session: RevisionSession) -> some View {
        let subject = revisionManager.subject(for: session)
        let accent = SubjectStyle.color(for: subject?.category ?? "")

        return HStack(spacing: 10) {
            Image(systemName: SubjectStyle.icon(for: subject?.category ?? ""))
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(accent)
                .frame(width: 28, height: 28)
                .background(Circle().fill(accent.opacity(0.12)))

            Text(subject?.name ?? L("common.unknown_subject"))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Text(session.scheduledDate, style: .time)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Tuile d'un cours

struct PadSubjectTile: View {
    let subject: Subject

    @EnvironmentObject var revisionManager: RevisionManager

    private var accent: Color {
        SubjectStyle.color(for: subject.category)
    }

    var body: some View {
        let progress = revisionManager.progress(for: subject)
        let ratio = revisionManager.progressRatio(for: subject)

        PadCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: SubjectStyle.icon(for: subject.category))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(accent)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(accent.opacity(0.12)))

                    VStack(alignment: .leading, spacing: 1) {
                        Text(subject.name)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.primary)
                            .lineLimit(1)

                        Text(String(format: L("pad.today.revisions_count"), progress.done, progress.total))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 0)
                }

                HStack(spacing: 8) {
                    PadProgressBar(ratio: ratio, color: accent, height: 5)

                    Text("\(Int((ratio * 100).rounded()))%")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Tuile « Ajouter un cours »

struct PadAddSubjectTile: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(PadTheme.accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(PadTheme.accentSoft))

                Text(L("pad.today.add_subject"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(PadTheme.accent)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .background(
                RoundedRectangle(cornerRadius: PadTheme.cardRadius, style: .continuous)
                    .fill(PadTheme.accentSoft.opacity(0.5))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
