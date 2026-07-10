//
//  AdvancedStatsView.swift
//  Planning Médecine
//

import SwiftUI

// MARK: - Vue principale des statistiques avancées
struct AdvancedStatsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @ObservedObject private var languageManager = LanguageManager.shared
    @ObservedObject private var rewardsManager = RewardsManager.shared
    @ObservedObject private var adMobManager = AdMobManager.shared
    @State private var selectedPeriod: StatsPeriod = .week
    @State private var showAdNotReady = false

    /// #2 — Regarder une pub récompensée pour débloquer les stats détaillées 24 h.
    private func unlockAdvancedStats() {
        guard let vc = ConsentManager.topViewController() else { return }
        let shown = adMobManager.showRewardedAd(from: vc) {
            DispatchQueue.main.async {
                RewardsManager.shared.grantStats24h()
            }
        }
        if !shown {
            // Filet de sécurité : aucune pub disponible (app non approuvée, pas de fill…)
            // → on débloque quand même pour ne JAMAIS bloquer l'accès aux statistiques.
            RewardsManager.shared.grantStats24h()
        }
    }

    enum StatsPeriod: String, CaseIterable {
        case week  = "week"
        case month = "month"
        case all   = "all"

        var label: String {
            switch self {
            case .week:  return L("stats.period.week")
            case .month: return L("stats.period.month")
            case .all:   return L("stats.period.all")
            }
        }
    }

    // MARK: - Données filtrées
    var filteredSessions: [RevisionSession] {
        let completed = revisionManager.sessions.filter { $0.completed }
        switch selectedPeriod {
        case .week:
            let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            return completed.filter { $0.scheduledDate >= cutoff }
        case .month:
            let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
            return completed.filter { $0.scheduledDate >= cutoff }
        case .all:
            return completed
        }
    }

    var totalRevisionTime: Int {
        filteredSessions.compactMap { $0.actualDuration }.reduce(0, +)
    }

    var averageConfidence: Double {
        let confidences = filteredSessions.compactMap { $0.confidence }
        guard !confidences.isEmpty else { return 0 }
        return Double(confidences.reduce(0, +)) / Double(confidences.count)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: ModernDesign.Spacing.lg) {
                statsHeader

                // #2 — Accès aux statistiques : débloqué 24 h via pub récompensée
                //       (ou pour les utilisateurs premium).
                if rewardsManager.isStatsUnlocked {
                    periodPicker
                    summaryCards
                    confidenceChartSection
                    heatmapSection
                    categoryBreakdownSection
                    streakSection
                } else {
                    lockedAdvancedCard
                }

                Spacer(minLength: 100)
            }
            .padding(.horizontal, ModernDesign.Spacing.lg)
            .padding(.top, ModernDesign.Spacing.lg)
        }
        // Réagit aux changements de langue comme les autres vues
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in }
        .alert(L("reward.ad_not_ready.title"), isPresented: $showAdNotReady) {
            Button(L("alert.ok"), role: .cancel) {}
        } message: {
            Text(L("reward.ad_not_ready.message"))
        }
    }

    // MARK: - Carte de déblocage des stats détaillées (#2)
    private var lockedAdvancedCard: some View {
        VStack(spacing: ModernDesign.Spacing.md) {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 40))
                .foregroundColor(ModernDesign.Colors.primary)

            Text(L("reward.stats.title"))
                .font(.system(size: 18, weight: .bold))
                .multilineTextAlignment(.center)

            Text(L("reward.stats.subtitle"))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button(action: unlockAdvancedStats) {
                HStack(spacing: 8) {
                    Image(systemName: "play.rectangle.fill")
                    Text(L("reward.stats.button"))
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(ModernDesign.Colors.primary)
                .cornerRadius(ModernDesign.CornerRadius.sm)
            }
        }
        .padding(ModernDesign.Spacing.lg)
        .frame(maxWidth: .infinity)
        .background(ModernDesign.Colors.surfaceBackground)
        .cornerRadius(ModernDesign.CornerRadius.md)
    }

    // MARK: - Header
    private var statsHeader: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(L("stats.title"))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                Text(L("stats.subtitle"))
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 30))
                .foregroundColor(ModernDesign.Colors.primary)
        }
    }

    // MARK: - Sélecteur de période
    private var periodPicker: some View {
        HStack(spacing: 0) {
            ForEach(StatsPeriod.allCases, id: \.label) { period in
                Button {
                    withAnimation(.spring()) { selectedPeriod = period }
                } label: {
                    Text(period.label)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(selectedPeriod == period ? .white : .secondary)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(
                            selectedPeriod == period
                                ? ModernDesign.Colors.primary
                                : Color.clear
                        )
                }
            }
        }
        .background(ModernDesign.Colors.surfaceBackground)
        .cornerRadius(ModernDesign.CornerRadius.sm)
    }

    // MARK: - Cartes résumé 2x2
    private var summaryCards: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: ModernDesign.Spacing.md) {
            SmallStatCard(
                title: L("stats.completed_sessions"),
                value: "\(filteredSessions.count)",
                icon: "checkmark.circle.fill",
                color: ModernDesign.Colors.success
            )
            SmallStatCard(
                title: L("stats.total_time"),
                value: formatTime(totalRevisionTime),
                icon: "clock.fill",
                color: ModernDesign.Colors.primary
            )
            SmallStatCard(
                title: L("stats.average_confidence"),
                value: averageConfidence > 0 ? String(format: "%.1f/5", averageConfidence) : "-",
                icon: "star.fill",
                color: ModernDesign.Colors.warning
            )
            SmallStatCard(
                title: L("stats.active_subjects"),
                value: "\(revisionManager.subjects.filter { !$0.isCompleted }.count)",
                icon: "book.fill",
                color: ModernDesign.Colors.accent
            )
        }
    }

    // MARK: - Graphique confiance
    private var confidenceChartSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle(L("stats.chart.confidence_title"), icon: "waveform.path.ecg")
                let points = confidenceOverTime()
                if points.isEmpty {
                    emptyState(L("stats.empty"))
                } else {
                    ConfidenceLineChart(dataPoints: points)
                        .frame(height: 160)
                }
            }
        }
    }

    // MARK: - Heatmap
    private var heatmapSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle(L("stats.heatmap.title"), icon: "calendar.badge.clock")
                WeeklyHeatmapView(
                    sessions: revisionManager.sessions.filter { $0.completed },
                    lessLabel: L("stats.heatmap.less"),
                    moreLabel: L("stats.heatmap.more")
                )
            }
        }
    }

    // MARK: - Répartition par catégorie
    private var categoryBreakdownSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle(L("stats.breakdown.title"), icon: "chart.pie.fill")
                let breakdown = categoryBreakdown()
                if breakdown.isEmpty {
                    emptyState(L("stats.empty"))
                } else {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ForEach(breakdown, id: \.category) { item in
                            CategoryBar(
                                item: item,
                                total: filteredSessions.count,
                                sessionLabel: L("stats.breakdown.sessions")
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Streak
    private var streakSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle(L("stats.streak.title"), icon: "flame.fill")
                let (current, best) = computeStreaks()
                HStack(spacing: ModernDesign.Spacing.lg) {
                    StreakBadge(
                        label: L("stats.streak.current"),
                        days: current,
                        daysUnit: L("stats.streak.days_unit"),
                        color: .orange
                    )
                    Divider().frame(height: 50)
                    StreakBadge(
                        label: L("stats.streak.best"),
                        days: best,
                        daysUnit: L("stats.streak.days_unit"),
                        color: ModernDesign.Colors.primary
                    )
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Helpers UI
    private func sectionTitle(_ text: String, icon: String) -> some View {
        HStack(spacing: ModernDesign.Spacing.sm) {
            Image(systemName: icon)
                .foregroundColor(ModernDesign.Colors.primary)
            Text(text)
                .font(.system(size: 16, weight: .semibold))
        }
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, ModernDesign.Spacing.lg)
    }

    private func formatTime(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return String(format: L("time.hours_minutes"), hours, mins)
        }
        return String(format: L("time.minutes_only"), mins)
    }

    // MARK: - Calculs
    private func confidenceOverTime() -> [(date: Date, confidence: Double)] {
        let calendar = Calendar.current
        let sessionsWithConf = filteredSessions
            .filter { $0.confidence != nil }
            .sorted { $0.scheduledDate < $1.scheduledDate }

        var grouped: [Date: [Int]] = [:]
        for session in sessionsWithConf {
            let day = calendar.startOfDay(for: session.scheduledDate)
            grouped[day, default: []].append(session.confidence!)
        }

        return grouped.map { (day, confs) in
            let avg = Double(confs.reduce(0, +)) / Double(confs.count)
            return (date: day, confidence: avg)
        }.sorted { $0.date < $1.date }
    }

    struct CategoryStat {
        let category: String
        let displayName: String
        let count: Int
        let totalMinutes: Int
        let avgConfidence: Double
    }

    private func categoryBreakdown() -> [CategoryStat] {
        var dict: [String: [RevisionSession]] = [:]
        for session in filteredSessions {
            if let subject = revisionManager.subjects.first(where: { $0.id == session.subjectId }) {
                dict[subject.category, default: []].append(session)
            }
        }
        return dict.map { (cat, sessions) in
            let confs = sessions.compactMap { $0.confidence }
            let avg = confs.isEmpty ? 0.0 : Double(confs.reduce(0, +)) / Double(confs.count)
            return CategoryStat(
                category: cat,
                displayName: CategoryManager.displayName(for: cat),
                count: sessions.count,
                totalMinutes: sessions.compactMap { $0.actualDuration }.reduce(0, +),
                avgConfidence: avg
            )
        }.sorted { $0.count > $1.count }
    }

    private func computeStreaks() -> (current: Int, best: Int) {
        let calendar = Calendar.current
        let allCompleted = revisionManager.sessions.filter { $0.completed }
        guard !allCompleted.isEmpty else { return (0, 0) }

        let activeDays = Set(allCompleted.map { calendar.startOfDay(for: $0.scheduledDate) })
        let sorted = activeDays.sorted()

        var best = 1
        var tempStreak = 1
        for i in 1..<sorted.count {
            let diff = calendar.dateComponents([.day], from: sorted[i - 1], to: sorted[i]).day ?? 0
            if diff == 1 {
                tempStreak += 1
                best = max(best, tempStreak)
            } else {
                tempStreak = 1
            }
        }

        // Vérifier si le streak actuel est encore actif
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let lastDay = sorted.last ?? today

        var current: Int
        if lastDay < yesterday {
            current = 0
        } else {
            current = 1
            var day = lastDay
            while true {
                let prev = calendar.date(byAdding: .day, value: -1, to: day)!
                if activeDays.contains(prev) {
                    current += 1
                    day = prev
                } else { break }
            }
        }

        return (current, best)
    }
}

// MARK: - Graphique linéaire confiance
struct ConfidenceLineChart: View {
    let dataPoints: [(date: Date, confidence: Double)]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxC = 5.0
            let count = dataPoints.count

            ZStack {
                // Lignes de référence
                ForEach([1.0, 2.0, 3.0, 4.0, 5.0], id: \.self) { level in
                    let y = h - (level / maxC) * h
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: w, y: y))
                    }
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                }

                if count > 1 {
                    // Zone remplie
                    Path { path in
                        for (i, point) in dataPoints.enumerated() {
                            let x = w * CGFloat(i) / CGFloat(count - 1)
                            let y = h - (point.confidence / maxC) * h
                            if i == 0 {
                                path.move(to: CGPoint(x: x, y: h))
                                path.addLine(to: CGPoint(x: x, y: y))
                            } else {
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                        }
                        path.addLine(to: CGPoint(x: w, y: h))
                        path.closeSubpath()
                    }
                    .fill(LinearGradient(
                        colors: [ModernDesign.Colors.primary.opacity(0.3), ModernDesign.Colors.primary.opacity(0.02)],
                        startPoint: .top, endPoint: .bottom
                    ))

                    // Courbe
                    Path { path in
                        for (i, point) in dataPoints.enumerated() {
                            let x = w * CGFloat(i) / CGFloat(count - 1)
                            let y = h - (point.confidence / maxC) * h
                            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                            else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                    }
                    .stroke(ModernDesign.Colors.primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    // Points
                    ForEach(0..<count, id: \.self) { i in
                        let x = w * CGFloat(i) / CGFloat(count - 1)
                        let y = h - (dataPoints[i].confidence / maxC) * h
                        Circle()
                            .fill(ModernDesign.Colors.primary)
                            .frame(width: 8, height: 8)
                            .position(x: x, y: y)
                    }

                } else if count == 1 {
                    let y = h - (dataPoints[0].confidence / maxC) * h
                    Circle()
                        .fill(ModernDesign.Colors.primary)
                        .frame(width: 10, height: 10)
                        .position(x: w / 2, y: y)
                }

                // Labels axe Y
                VStack {
                    Text("5").font(.system(size: 9)).foregroundColor(.secondary)
                    Spacer()
                    Text("3").font(.system(size: 9)).foregroundColor(.secondary)
                    Spacer()
                    Text("1").font(.system(size: 9)).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Heatmap hebdomadaire (12 semaines)
struct WeeklyHeatmapView: View {
    let sessions: [RevisionSession]
    let lessLabel: String
    let moreLabel: String

    private let calendar = Calendar.current
    private let columns = 12

    var body: some View {
        let grid = buildGrid()
        // Initiales des jours localisées via Calendar
        let daySymbols = localizedDayInitials()

        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top, spacing: 4) {
                // Labels jours
                VStack(spacing: 4) {
                    ForEach(daySymbols, id: \.self) { d in
                        Text(d)
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                            .frame(width: 14, height: 14)
                    }
                }

                // Grille
                HStack(spacing: 4) {
                    ForEach(0..<columns, id: \.self) { col in
                        VStack(spacing: 4) {
                            ForEach(0..<7, id: \.self) { row in
                                let count = grid[col][row]
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(heatmapColor(for: count))
                                    .frame(width: 14, height: 14)
                            }
                        }
                    }
                }
            }

            // Légende
            HStack(spacing: 6) {
                Text(lessLabel)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                ForEach([0, 1, 2, 3, 4], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(heatmapColor(for: level))
                        .frame(width: 12, height: 12)
                }
                Text(moreLabel)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)
        }
    }

    /// Initiales des jours de la semaine depuis lundi, issues du Calendar système
    private func localizedDayInitials() -> [String] {
        var symbols = calendar.shortWeekdaySymbols // dim, lun, mar...
        // Réordonner pour commencer lundi (index 1) au lieu de dimanche (index 0)
        let sunday = symbols.removeFirst()
        symbols.append(sunday)
        return symbols.map { String($0.prefix(1)).uppercased() }
    }

    private func buildGrid() -> [[Int]] {
        let today = calendar.startOfDay(for: Date())

        var countByDay: [Date: Int] = [:]
        for session in sessions {
            let day = calendar.startOfDay(for: session.scheduledDate)
            countByDay[day, default: 0] += 1
        }

        let weekday = calendar.component(.weekday, from: today)
        let daysToMonday = (weekday + 5) % 7
        let thisMonday = calendar.date(byAdding: .day, value: -daysToMonday, to: today)!
        let startMonday = calendar.date(byAdding: .weekOfYear, value: -(columns - 1), to: thisMonday)!

        var grid = Array(repeating: Array(repeating: 0, count: 7), count: columns)
        for col in 0..<columns {
            for row in 0..<7 {
                let day = calendar.date(byAdding: .day, value: col * 7 + row, to: startMonday)!
                grid[col][row] = day <= today ? (countByDay[day] ?? 0) : -1
            }
        }
        return grid
    }

    private func heatmapColor(for count: Int) -> Color {
        switch count {
        case -1: return Color.clear
        case 0:  return Color(.systemGray5)
        case 1:  return ModernDesign.Colors.primary.opacity(0.3)
        case 2:  return ModernDesign.Colors.primary.opacity(0.55)
        case 3:  return ModernDesign.Colors.primary.opacity(0.75)
        default: return ModernDesign.Colors.primary
        }
    }
}

// MARK: - Barre par catégorie
struct CategoryBar: View {
    let item: AdvancedStatsView.CategoryStat
    let total: Int
    let sessionLabel: String

    private var ratio: CGFloat {
        total > 0 ? CGFloat(item.count) / CGFloat(total) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.displayName)
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Text("\(item.count) \(sessionLabel)")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                if item.avgConfidence > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundColor(ModernDesign.Colors.warning)
                        Text(String(format: "%.1f", item.avgConfidence))
                            .font(.system(size: 12, weight: .semibold))
                    }
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemGray5))
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(LinearGradient(
                            colors: [ModernDesign.Colors.primary, ModernDesign.Colors.accent],
                            startPoint: .leading, endPoint: .trailing
                        ))
                        .frame(width: geo.size.width * ratio, height: 8)
                }
            }
            .frame(height: 8)
        }
    }
}

// MARK: - Petite carte stat
struct SmallStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        ModernCard(padding: ModernDesign.Spacing.md) {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.sm) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(color)
                    Spacer()
                }
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Badge streak
struct StreakBadge: View {
    let label: String
    let days: Int
    let daysUnit: String
    let color: Color

    var body: some View {
        VStack(spacing: ModernDesign.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(days)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                Text(daysUnit)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(color.opacity(0.8))
            }
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}
