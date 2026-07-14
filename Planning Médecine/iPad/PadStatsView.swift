//
//  PadStatsView.swift
//  Planning Médecine
//
//  Statistiques iPad : 4 indicateurs avec comparaison à la période précédente,
//  courbe de progression, répartition par matière en anneau, série d'activité
//  et carte d'activité. Le déverrouillage 24 h par pub récompensée est conservé
//  à l'identique de la vue iPhone.
//

import SwiftUI

struct PadStatsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @ObservedObject private var rewardsManager = RewardsManager.shared
    @ObservedObject private var adMobManager = AdMobManager.shared
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.padAvailableWidth) private var availableWidth

    @State private var selectedPeriod: AdvancedStatsView.StatsPeriod = .week
    @State private var showAdNotReady = false

    private var isCompact: Bool { horizontalSizeClass == .compact }

    private var contentWidth: CGFloat {
        let usable = availableWidth - 2 * PadTheme.pageMargin(isCompact)
        return isCompact ? usable : min(usable, PadTheme.contentMaxWidth)
    }

    /// L'anneau et sa légende ne tiennent pas à côté de la série en portrait.
    private var stacksPairs: Bool {
        isCompact || contentWidth < PadTheme.stackingThreshold
    }

    private var kpiColumns: Int {
        PadTheme.columnCount(
            width: contentWidth,
            minimum: 165,
            gutter: PadTheme.gutter(isCompact),
            maximum: 4
        )
    }

    /// Assiduité : révisions validées sur celles déjà échues. « — » tant qu'aucune
    /// révision n'est arrivée à échéance.
    private var upToDateText: String {
        guard let ratio = revisionManager.upToDateRatio else { return "—" }
        return "\(Int((ratio * 100).rounded()))%"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PadTheme.sectionSpacing(isCompact)) {
                header

                if rewardsManager.isStatsUnlocked {
                    summaryCards
                    progressChartCard

                    // Côte à côte si la largeur le permet, empilées sinon.
                    if stacksPairs {
                        VStack(spacing: PadTheme.gutter(isCompact)) {
                            breakdownCard
                            streakCard
                        }
                    } else {
                        HStack(alignment: .top, spacing: PadTheme.gutter) {
                            breakdownCard
                            streakCard
                        }
                    }

                    heatmapCard

                    PadDailyTipCard()
                } else {
                    lockedCard
                }
            }
            .padPage(compact: isCompact)
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in }
        .alert(L("reward.ad_not_ready.title"), isPresented: $showAdNotReady) {
            Button(L("alert.ok"), role: .cancel) {}
        } message: {
            Text(L("reward.ad_not_ready.message"))
        }
    }

    // MARK: - En-tête et sélecteur de période

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("stats.title"))
                        .font(.system(size: isCompact ? 30 : 34, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text(L("stats.subtitle"))
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.secondary)
                }

                Spacer()

                if rewardsManager.isStatsUnlocked && !isCompact {
                    periodMenu
                }
            }

            if rewardsManager.isStatsUnlocked && isCompact {
                periodMenu
            }
        }
    }

    private var periodMenu: some View {
        Menu {
            ForEach(AdvancedStatsView.StatsPeriod.allCases, id: \.rawValue) { period in
                Button(period.label) { selectedPeriod = period }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)

                Text(selectedPeriod.label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)

                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(PadTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(PadTheme.hairline, lineWidth: 1)
                    )
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    // MARK: - Déblocage par pub récompensée (identique à l'iPhone)

    private var lockedCard: some View {
        PadCard(padding: 40) {
            VStack(spacing: 14) {
                Image(systemName: "chart.xyaxis.line")
                    .font(.system(size: 44))
                    .foregroundColor(PadTheme.accent)

                Text(L("reward.stats.title"))
                    .font(.system(size: 20, weight: .bold))
                    .multilineTextAlignment(.center)

                Text(L("reward.stats.subtitle"))
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Button(action: unlockAdvancedStats) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.rectangle.fill")
                        Text(L("reward.stats.button"))
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(PadTheme.accent)
                    )
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// Reprise exacte de la logique iPhone : si aucune pub n'est disponible,
    /// on débloque quand même pour ne jamais bloquer l'accès aux statistiques.
    private func unlockAdvancedStats() {
        guard let vc = ConsentManager.topViewController() else { return }
        let shown = adMobManager.showRewardedAd(from: vc) {
            DispatchQueue.main.async {
                RewardsManager.shared.grantStats24h()
            }
        }
        if !shown {
            RewardsManager.shared.grantStats24h()
        }
    }

    // MARK: - Indicateurs

    private var summaryCards: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), spacing: PadTheme.gutter(isCompact)),
                count: kpiColumns
            ),
            spacing: PadTheme.gutter(isCompact)
        ) {
            PadKPICard(
                icon: "book.fill",
                color: SubjectStyle.color(for: "anatomy"),
                value: "\(stats.subjectsStudied)",
                title: L("pad.stats.subjects_studied"),
                delta: deltaLabel(stats.subjectsStudied - previousStats.subjectsStudied)
            )

            PadKPICard(
                icon: "clock.fill",
                color: SubjectStyle.color(for: "biochemistry"),
                value: formatTime(stats.totalMinutes),
                title: L("stats.total_time"),
                delta: deltaTimeLabel(stats.totalMinutes - previousStats.totalMinutes)
            )

            PadKPICard(
                icon: "target",
                color: SubjectStyle.color(for: "physiology"),
                value: upToDateText,
                title: L("pad.stats.up_to_date"),
                delta: nil
            )

            PadKPICard(
                icon: "checkmark.circle.fill",
                color: PadTheme.accent,
                value: "\(stats.completedCount)",
                title: L("stats.completed_sessions"),
                delta: deltaLabel(stats.completedCount - previousStats.completedCount)
            )
        }
    }

    // MARK: - Courbe de progression

    private var progressChartCard: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("pad.stats.daily_progress"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                let series = dailyProgressSeries()

                if series.isEmpty {
                    Text(L("stats.empty"))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else if isCompact {
                    // Le pourcentage passe au-dessus : le graphique garde toute la largeur.
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Text(upToDateText)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(PadTheme.accent)

                            Text(L("pad.stats.up_to_date"))
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }

                        PadPercentChart(series: series)
                            .frame(height: 170)
                    }
                } else {
                    HStack(alignment: .center, spacing: 24) {
                        PadPercentChart(series: series)
                            .frame(height: 190)

                        VStack(spacing: 2) {
                            Text(upToDateText)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundColor(PadTheme.accent)

                            Text(L("pad.stats.up_to_date"))
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(width: 110)
                    }
                }
            }
        }
    }

    // MARK: - Répartition par matière

    private var breakdownCard: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("stats.breakdown.title"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                let slices = categorySlices()

                if slices.isEmpty {
                    Text(L("stats.empty"))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else {
                    HStack(spacing: isCompact ? 16 : 24) {
                        PadDonutChart(slices: slices)
                            .frame(width: isCompact ? 120 : 150, height: isCompact ? 120 : 150)

                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(slices) { slice in
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(slice.color)
                                        .frame(width: 8, height: 8)

                                    Text(slice.name)
                                        .font(.system(size: 13))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)

                                    Spacer(minLength: 8)

                                    Text("\(Int((slice.ratio * 100).rounded()))%")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Série d'activité

    private var streakCard: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("pad.stats.streak_title"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                HStack(spacing: 16) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 26))
                        .foregroundColor(.orange)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(Color.orange.opacity(0.12)))

                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(revisionManager.currentStreak)")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text(L("pad.stats.consecutive_days"))
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 0)

                    // Meilleure série, conservée depuis la vue iPhone.
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(bestStreak)")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(PadTheme.accent)

                        Text(L("stats.streak.best"))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }

                HStack(spacing: 0) {
                    ForEach(Array(weekdayInitials.enumerated()), id: \.offset) { index, initial in
                        VStack(spacing: 8) {
                            Text(initial.uppercased())
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.secondary)

                            Circle()
                                .fill(isDayActive(index) ? Color.orange : Color.secondary.opacity(0.2))
                                .frame(width: 10, height: 10)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private var heatmapCard: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 16) {
                Text(L("stats.heatmap.title"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)

                WeeklyHeatmapView(
                    sessions: revisionManager.sessions.filter { $0.completed },
                    lessLabel: L("stats.heatmap.less"),
                    moreLabel: L("stats.heatmap.more")
                )
            }
        }
    }

    // MARK: - Calculs

    private struct PeriodStats {
        var completedCount = 0
        var totalMinutes = 0
        var subjectsStudied = 0
    }

    /// Sessions validées sur une fenêtre de temps.
    private func sessions(from start: Date?, to end: Date) -> [RevisionSession] {
        revisionManager.sessions.filter { session in
            guard session.completed, session.scheduledDate <= end else { return false }
            guard let start else { return true }
            return session.scheduledDate >= start
        }
    }

    private var periodLengthInDays: Int? {
        switch selectedPeriod {
        case .week: return 7
        case .month: return 30
        case .all: return nil
        }
    }

    private func makeStats(_ sessions: [RevisionSession]) -> PeriodStats {
        var stats = PeriodStats()
        stats.completedCount = sessions.count
        stats.totalMinutes = sessions.compactMap { $0.actualDuration }.reduce(0, +)
        stats.subjectsStudied = Set(sessions.map { $0.subjectId }).count
        return stats
    }

    private var stats: PeriodStats {
        let now = Date()
        guard let days = periodLengthInDays else {
            return makeStats(sessions(from: nil, to: now))
        }
        let start = Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
        return makeStats(sessions(from: start, to: now))
    }

    /// Même durée, décalée d'une période en arrière : sert aux écarts « vs période précédente ».
    private var previousStats: PeriodStats {
        guard let days = periodLengthInDays else { return PeriodStats() }
        let now = Date()
        let calendar = Calendar.current
        let end = calendar.date(byAdding: .day, value: -days, to: now) ?? now
        let start = calendar.date(byAdding: .day, value: -days * 2, to: now) ?? now
        return makeStats(sessions(from: start, to: end))
    }

    private func deltaLabel(_ delta: Int) -> String? {
        guard periodLengthInDays != nil, delta != 0 else { return nil }
        let sign = delta > 0 ? "+" : ""
        return "\(sign)\(delta) \(L("pad.stats.vs_previous"))"
    }

    private func deltaTimeLabel(_ deltaMinutes: Int) -> String? {
        guard periodLengthInDays != nil, deltaMinutes != 0 else { return nil }
        let sign = deltaMinutes > 0 ? "+" : "-"
        return "\(sign)\(formatTime(abs(deltaMinutes))) \(L("pad.stats.vs_previous"))"
    }

    /// Part des révisions déjà validées, jour après jour, sur la période affichée.
    private func dailyProgressSeries() -> [Double] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = periodLengthInDays ?? 30
        let allSessions = revisionManager.sessions

        guard !allSessions.isEmpty else { return [] }

        return (0..<days).compactMap { offset -> Double? in
            guard let day = calendar.date(byAdding: .day, value: -(days - 1 - offset), to: today) else { return nil }
            let dueByThatDay = allSessions.filter { calendar.startOfDay(for: $0.scheduledDate) <= day }
            guard !dueByThatDay.isEmpty else { return 0 }
            let done = dueByThatDay.filter { $0.completed }.count
            return Double(done) / Double(dueByThatDay.count)
        }
    }

    private func categorySlices() -> [PadDonutChart.Slice] {
        let periodSessions: [RevisionSession] = {
            let now = Date()
            guard let days = periodLengthInDays else { return sessions(from: nil, to: now) }
            let start = Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
            return sessions(from: start, to: now)
        }()

        var counts: [String: Int] = [:]
        for session in periodSessions {
            guard let subject = revisionManager.subject(for: session) else { continue }
            counts[subject.category, default: 0] += 1
        }

        let total = counts.values.reduce(0, +)
        guard total > 0 else { return [] }

        return counts
            .sorted { $0.value > $1.value }
            .map { key, count in
                PadDonutChart.Slice(
                    id: key,
                    name: CategoryManager.displayName(for: key),
                    ratio: Double(count) / Double(total),
                    color: SubjectStyle.color(for: key)
                )
            }
    }

    private var bestStreak: Int {
        let calendar = Calendar.current
        let activeDays = Set(
            revisionManager.sessions.filter { $0.completed }
                .map { calendar.startOfDay(for: $0.scheduledDate) }
        ).sorted()

        guard !activeDays.isEmpty else { return 0 }

        var best = 1
        var run = 1
        for index in 1..<activeDays.count {
            let diff = calendar.dateComponents([.day], from: activeDays[index - 1], to: activeDays[index]).day ?? 0
            if diff == 1 {
                run += 1
                best = max(best, run)
            } else {
                run = 1
            }
        }
        return best
    }

    private var weekdayInitials: [String] {
        let symbols = Calendar.current.veryShortWeekdaySymbols
        guard symbols.count == 7 else { return [] }
        return Array(symbols[1...6]) + [symbols[0]]
    }

    private func isDayActive(_ index: Int) -> Bool {
        let activity = revisionManager.weekActivity
        guard activity.indices.contains(index) else { return false }
        return activity[index]
    }

    private func formatTime(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return String(format: L("time.hours_minutes"), hours, mins)
        }
        return String(format: L("time.minutes_only"), mins)
    }
}

// MARK: - Carte indicateur

struct PadKPICard: View {
    let icon: String
    let color: Color
    let value: String
    let title: String
    let delta: String?

    var body: some View {
        PadCard {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(color)
                    .frame(width: 42, height: 42)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(color.opacity(0.12))
                    )

                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(title)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let delta {
                    Text(delta)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
    }
}

// MARK: - Courbe en pourcentage

struct PadPercentChart: View {
    /// Valeurs entre 0 et 1, une par jour.
    let series: [Double]

    private let gridLevels: [Double] = [0, 0.25, 0.5, 0.75, 1]

    var body: some View {
        HStack(spacing: 10) {
            // Axe Y
            VStack(alignment: .trailing, spacing: 0) {
                ForEach(gridLevels.reversed(), id: \.self) { level in
                    Text("\(Int(level * 100))%")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .frame(width: 34)

            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    ForEach(gridLevels, id: \.self) { level in
                        Path { path in
                            let y = geo.size.height * (1 - level)
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: geo.size.width, y: y))
                        }
                        .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
                    }

                    let points = pointsIn(size: geo.size)

                    if points.count > 1 {
                        Path { path in
                            path.move(to: points[0])
                            for point in points.dropFirst() {
                                path.addLine(to: point)
                            }
                        }
                        .stroke(
                            PadTheme.accent,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                        )

                        // Au-delà d'une dizaine de points (période 30 j), les pastilles
                        // se chevauchent et brouillent la courbe.
                        if points.count <= 10 {
                            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                                Circle()
                                    .fill(PadTheme.accent)
                                    .frame(width: 7, height: 7)
                                    .position(point)
                            }
                        }
                    }
                }
            }
        }
    }

    private func pointsIn(size: CGSize) -> [CGPoint] {
        guard series.count > 1 else { return [] }
        let stepX = size.width / CGFloat(series.count - 1)
        return series.enumerated().map { index, value in
            CGPoint(
                x: CGFloat(index) * stepX,
                y: size.height * (1 - CGFloat(max(0, min(1, value))))
            )
        }
    }
}

// MARK: - Anneau de répartition

struct PadDonutChart: View {
    struct Slice: Identifiable {
        let id: String
        let name: String
        let ratio: Double
        let color: Color
    }

    let slices: [Slice]

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let lineWidth = size * 0.28
            let radius = (size - lineWidth) / 2
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            ZStack {
                ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                    Path { path in
                        path.addArc(
                            center: center,
                            radius: radius,
                            startAngle: startAngle(at: index),
                            endAngle: endAngle(at: index),
                            clockwise: false
                        )
                    }
                    .stroke(slice.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                }
            }
        }
    }

    private func startAngle(at index: Int) -> Angle {
        let preceding = slices.prefix(index).reduce(0.0) { $0 + $1.ratio }
        return .degrees(preceding * 360 - 90)
    }

    private func endAngle(at index: Int) -> Angle {
        let through = slices.prefix(index + 1).reduce(0.0) { $0 + $1.ratio }
        // Léger retrait pour laisser un filet entre les parts.
        return .degrees(through * 360 - 90 - 1.5)
    }
}
