//
//  PadPlanningView.swift
//  Planning Médecine
//
//  Planning iPad : navigation par semaine, sélection d'un jour, sessions
//  détaillées avec créneau horaire. Réutilise les mêmes actions que la vue
//  iPhone : vue mensuelle, validation de session, timer.
//

import SwiftUI

struct PadPlanningView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isCompact: Bool { horizontalSizeClass == .compact }

    @State private var weekStart: Date = PadPlanningView.startOfWeek(for: Date())
    @State private var selectedDay: Date = Calendar.current.startOfDay(for: Date())

    @State private var showMonthlyCalendar = false
    @State private var completionSession: RevisionSession?
    @State private var timerSubject: Subject?
    @State private var showTimer = false

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2 // Lundi
        return calendar
    }

    private var weekDays: [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
    }

    /// Sessions du jour sélectionné, les plus tôt en premier.
    private var sessionsOfSelectedDay: [RevisionSession] {
        revisionManager.sessions
            .filter { calendar.isDate($0.scheduledDate, inSameDayAs: selectedDay) }
            .sorted { $0.scheduledDate < $1.scheduledDate }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PadTheme.sectionSpacing(isCompact)) {
                header

                weekNavigator

                PadWeekStrip(
                    days: weekDays,
                    selectedDay: $selectedDay,
                    hasSessions: hasPendingSessions(on:)
                )

                daySessionsSection

                PadDailyTipCard()
            }
            .padPage(compact: isCompact)
        }
        .sheet(isPresented: $showMonthlyCalendar) {
            NavigationView {
                MonthlyCalendarView()
                    .navigationTitle(L("calendar.title"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button {
                                showMonthlyCalendar = false
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
            }
        }
        .sheet(item: $completionSession) { session in
            ModernCompletionView(session: session)
                .environmentObject(revisionManager)
        }
        .sheet(isPresented: $showTimer) {
            RevisionTimerView(subject: timerSubject)
        }
    }

    // MARK: - En-tête

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("planning.title"))
                        .font(.system(size: isCompact ? 30 : 34, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text(L("planning.subtitle"))
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.secondary)
                }

                Spacer()

                if !isCompact {
                    PadStreakCard()
                }
            }

            if isCompact {
                PadStreakCard()
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Navigation de semaine

    private var weekNavigator: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                circleButton("chevron.left") { shiftWeek(by: -1) }

                Text(weekRangeLabel)
                    .font(.system(size: isCompact ? 14 : 16, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                circleButton("chevron.right") { shiftWeek(by: 1) }

                Spacer()

                // Sur iPad les deux boutons tiennent sur la même ligne.
                if !isCompact {
                    monthButton
                    todayButton
                }
            }

            // Sur iPhone ils passent sur une seconde ligne, à parts égales.
            if isCompact {
                HStack(spacing: 10) {
                    monthButton.frame(maxWidth: .infinity)
                    todayButton.frame(maxWidth: .infinity)
                }
            }
        }
    }

    /// Vue mensuelle, conservée depuis la vue Planning iPhone.
    private var monthButton: some View {
        Button {
            showMonthlyCalendar = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                Text(L("calendar.month_button"))
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(PadTheme.accent)
            .frame(maxWidth: isCompact ? .infinity : nil)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Capsule().fill(PadTheme.accentSoft))
        }
        .buttonStyle(.plain)
    }

    private var todayButton: some View {
        Button(action: goToToday) {
            Text(L("date.today"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
                .frame(maxWidth: isCompact ? .infinity : nil)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(
                    Capsule()
                        .fill(PadTheme.card)
                        .overlay(Capsule().stroke(PadTheme.hairline, lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    private func circleButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)
                .frame(width: 34, height: 34)
                .background(
                    Circle()
                        .fill(PadTheme.card)
                        .overlay(Circle().stroke(PadTheme.hairline, lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    /// Ex. « 10 – 16 septembre 2024 ».
    private var weekRangeLabel: String {
        guard let end = calendar.date(byAdding: .day, value: 6, to: weekStart) else { return "" }

        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale.current
        dayFormatter.dateFormat = "d"

        let fullFormatter = DateFormatter()
        fullFormatter.locale = Locale.current
        fullFormatter.dateFormat = "d MMMM yyyy"

        return "\(dayFormatter.string(from: weekStart)) – \(fullFormatter.string(from: end))"
    }

    // MARK: - Sessions du jour

    private var daySessionsSection: some View {
        VStack(spacing: PadTheme.gutter(isCompact)) {
            if sessionsOfSelectedDay.isEmpty {
                PadCard(padding: 32) {
                    VStack(spacing: 10) {
                        Image(systemName: "calendar.badge.checkmark")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)

                        Text(L("pad.planning.no_sessions_day"))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                ForEach(sessionsOfSelectedDay) { session in
                    PadPlanningRow(
                        session: session,
                        onStart: { startTimer(for: session) },
                        onOpen: { completionSession = session }
                    )
                }
            }
        }
    }

    // MARK: - Actions

    private func hasPendingSessions(on day: Date) -> Bool {
        revisionManager.sessions.contains {
            !$0.completed && calendar.isDate($0.scheduledDate, inSameDayAs: day)
        }
    }

    private func shiftWeek(by offset: Int) {
        guard let newStart = calendar.date(byAdding: .weekOfYear, value: offset, to: weekStart) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            weekStart = newStart
            // On garde le même jour de la semaine que la sélection courante.
            let weekday = calendar.dateComponents([.weekday], from: selectedDay).weekday ?? 2
            let offsetInWeek = (weekday + 5) % 7
            selectedDay = calendar.date(byAdding: .day, value: offsetInWeek, to: newStart) ?? newStart
        }
    }

    private func goToToday() {
        withAnimation(.easeInOut(duration: 0.2)) {
            let today = calendar.startOfDay(for: Date())
            weekStart = PadPlanningView.startOfWeek(for: today)
            selectedDay = today
        }
    }

    private func startTimer(for session: RevisionSession) {
        timerSubject = revisionManager.subject(for: session)
        showTimer = true
    }

    static func startOfWeek(for date: Date) -> Date {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        let day = calendar.startOfDay(for: date)
        return calendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day
    }
}

// MARK: - Bandeau des 7 jours

struct PadWeekStrip: View {
    let days: [Date]
    @Binding var selectedDay: Date
    let hasSessions: (Date) -> Bool

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isCompact: Bool { horizontalSizeClass == .compact }
    private let calendar = Calendar.current

    var body: some View {
        PadCard(padding: 0) {
            HStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                    dayCell(day)

                    // Les séparateurs sautent sur iPhone : 7 colonnes y sont déjà serrées.
                    if index < days.count - 1 && !isCompact {
                        Rectangle()
                            .fill(PadTheme.hairline)
                            .frame(width: 1, height: 44)
                    }
                }
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isToday = calendar.isDateInToday(day)

        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedDay = calendar.startOfDay(for: day)
            }
        } label: {
            VStack(spacing: 4) {
                Text(weekdayLabel(day))
                    .font(.system(size: isCompact ? 10 : 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Text(dayNumber(day))
                    .font(.system(size: isCompact ? 16 : 19, weight: .bold, design: .rounded))
                    .foregroundColor(isToday ? PadTheme.accent : .primary)

                Circle()
                    .fill(hasSessions(day) ? PadTheme.accent : .clear)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, isCompact ? 10 : 14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? PadTheme.accentSoft : .clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isSelected ? PadTheme.accent.opacity(0.5) : .clear, lineWidth: 1)
                    )
                    .padding(isCompact ? 2 : 4)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func weekdayLabel(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        // Une seule lettre sur iPhone, sinon les 7 colonnes ne tiennent pas.
        formatter.dateFormat = isCompact ? "EEEEE" : "EEE"
        return formatter.string(from: day).capitalized
    }

    private func dayNumber(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "d"
        return formatter.string(from: day)
    }
}

// MARK: - Ligne d'une session

struct PadPlanningRow: View {
    let session: RevisionSession
    let onStart: () -> Void
    let onOpen: () -> Void

    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isCompact: Bool { horizontalSizeClass == .compact }

    private var subject: Subject? {
        revisionManager.subject(for: session)
    }

    private var accent: Color {
        SubjectStyle.color(for: subject?.category ?? "")
    }

    /// Créneau déduit de l'heure planifiée et de la durée estimée du cours.
    private var timeRange: (start: String, end: String) {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "HH:mm"

        let start = session.scheduledDate
        let end = Calendar.current.date(
            byAdding: .minute,
            value: subject?.estimatedDuration ?? 30,
            to: start
        ) ?? start

        return (formatter.string(from: start), formatter.string(from: end))
    }

    var body: some View {
        PadCard {
            HStack(spacing: isCompact ? 12 : 18) {
                // Sur iPad l'horaire occupe sa propre colonne à gauche ; sur iPhone
                // il repasse au-dessus du nom, faute de largeur.
                if !isCompact {
                    VStack(spacing: 2) {
                        Text(timeRange.start)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.primary)

                        Text("–")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)

                        Text(timeRange.end)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    .frame(width: 58)
                }

                Image(systemName: SubjectStyle.icon(for: subject?.category ?? ""))
                    .font(.system(size: isCompact ? 18 : 22, weight: .medium))
                    .foregroundColor(accent)
                    .frame(width: isCompact ? 44 : 52, height: isCompact ? 44 : 52)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(accent.opacity(0.12))
                    )

                VStack(alignment: .leading, spacing: 5) {
                    if isCompact {
                        Text("\(timeRange.start) – \(timeRange.end)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                    }

                    Text(subject?.name ?? L("common.unknown_subject"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    if !isCompact {
                        Text(CategoryManager.displayName(for: subject?.category ?? ""))
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }

                    // Le badge porte l'étape de la méthode des J, l'info utile ici.
                    Text("J+\(session.jDay)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(accent.opacity(0.12)))
                }

                Spacer(minLength: 0)

                if session.completed {
                    if isCompact {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(ModernDesign.Colors.success)
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                            Text(L("pad.planning.done"))
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(ModernDesign.Colors.success)
                    }
                } else {
                    Button(action: onStart) {
                        Text(L("pad.planning.start"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(accent)
                            .padding(.horizontal, isCompact ? 14 : 20)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(accent.opacity(0.12))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        // Comme sur iPhone : toucher la carte ouvre la validation de la session.
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
    }
}

// MARK: - Conseil du jour

/// Carte de conseil réutilisable. `tipPrefix` désigne une famille de clés
/// numérotées (« pad.planning.tip.1 » … « .4 »).
struct PadDailyTipCard: View {
    var titleKey: String = "pad.planning.tip_title"
    var tipPrefix: String = "pad.planning.tip"
    var icon: String = "sparkles"
    var illustration: String = "target"

    /// Conseil stable sur la journée, qui tourne d'un jour à l'autre.
    private var tip: String {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        let index = (day % 4) + 1
        return L("\(tipPrefix).\(index)")
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(PadTheme.accent)

            VStack(alignment: .leading, spacing: 4) {
                Text(L(titleKey))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)

                Text(tip)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Image(systemName: illustration)
                .font(.system(size: 34))
                .foregroundColor(PadTheme.accent.opacity(0.5))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: PadTheme.cardRadius, style: .continuous)
                .fill(PadTheme.accentSoft.opacity(0.6))
        )
    }
}
