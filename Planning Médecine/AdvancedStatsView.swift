//
//  AdvancedStatsView.swift
//  Planning Médecine
//

import SwiftUI

// MARK: - Vue principale des statistiques avancées
struct AdvancedStatsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @State private var selectedPeriod: StatsPeriod = .week

    enum StatsPeriod: String, CaseIterable {
        case week  = "7j"
        case month = "30j"
        case all   = "Tout"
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

                // Header
                statsHeader

                // Sélecteur de période
                periodPicker

                // Cartes résumé (2x2)
                summaryCards

                // Graphique confiance dans le temps
                confidenceChartSection

                // Heatmap annuelle
                heatmapSection

                // Répartition par matière
                categoryBreakdownSection

                // Streak
                streakSection

                Spacer(minLength: 100)
            }
            .padding(.horizontal, ModernDesign.Spacing.lg)
            .padding(.top, ModernDesign.Spacing.lg)
        }
    }

    // MARK: - Header
    private var statsHeader: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Statistiques")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                Text("Analyse de tes révisions")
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
            ForEach(StatsPeriod.allCases, id: \.self) { period in
                Button {
                    withAnimation(.spring()) { selectedPeriod = period }
                } label: {
                    Text(period.rawValue)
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

    // MARK: - Cartes résumé
    private var summaryCards: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: ModernDesign.Spacing.md) {
            SmallStatCard(
                title: "Sessions",
                value: "\(filteredSessions.count)",
                icon: "checkmark.circle.fill",
                color: ModernDesign.Colors.success
            )
            SmallStatCard(
                title: "Temps total",
                value: formatTime(totalRevisionTime),
                icon: "clock.fill",
                color: ModernDesign.Colors.primary
            )
            SmallStatCard(
                title: "Confiance moy.",
                value: averageConfidence > 0 ? String(format: "%.1f/5", averageConfidence) : "-",
                icon: "star.fill",
                color: ModernDesign.Colors.warning
            )
            SmallStatCard(
                title: "Matières actives",
                value: "\(revisionManager.subjects.filter { !$0.isCompleted }.count)",
                icon: "book.fill",
                color: ModernDesign.Colors.accent
            )
        }
    }

    // MARK: - Graphique confiance dans le temps
    private var confidenceChartSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle("Évolution de la confiance", icon: "waveform.path.ecg")

                let points = confidenceOverTime()

                if points.isEmpty {
                    emptyState("Pas encore de données\npour cette période")
                } else {
                    ConfidenceLineChart(dataPoints: points)
                        .frame(height: 160)
                }
            }
        }
    }

    // MARK: - Heatmap annuelle
    private var heatmapSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle("Activité des 12 dernières semaines", icon: "calendar.badge.clock")
                WeeklyHeatmapView(sessions: revisionManager.sessions.filter { $0.completed })
            }
        }
    }

    // MARK: - Répartition par matière
    private var categoryBreakdownSection: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                sectionTitle("Répartition par matière", icon: "chart.pie.fill")

                let breakdown = categoryBreakdown()

                if breakdown.isEmpty {
                    emptyState("Aucune session complétée")
                } else {
                    VStack(spacing: ModernDesign.Spacing.sm) {
                        ForEach(breakdown, id: \.category) { item in
                            CategoryBar(item: item, total: filteredSessions.count)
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
                sectionTitle("Régularité", icon: "flame.fill")

                let (current, best) = computeStreaks()

                HStack(spacing: ModernDesign.Spacing.lg) {
                    StreakBadge(label: "Streak actuel", days: current, color: .orange)
                    Divider().frame(height: 50)
                    StreakBadge(label: "Meilleur streak", days: best, color: ModernDesign.Colors.primary)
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
        if hours > 0 { return "\(hours)h\(mins)m" }
        return "\(mins)m"
    }

    // MARK: - Calculs
    private func confidenceOverTime() -> [(date: Date, confidence: Double)] {
        let calendar = Calendar.current
        let sessionsWithConf = filteredSessions
            .filter { $0.confidence != nil }
            .sorted { $0.scheduledDate < $1.scheduledDate }

        // Regrouper par jour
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

        // Ensemble des jours avec au moins une révision
        let activeDays = Set(allCompleted.map { calendar.startOfDay(for: $0.scheduledDate) })
        let sorted = activeDays.sorted()

        var best = 1
        var current = 1
        for i in 1..<sorted.count {
            let diff = calendar.dateComponents([.day], from: sorted[i - 1], to: sorted[i]).day ?? 0
            if diff == 1 {
                current += 1
                best = max(best, current)
            } else {
                current = 1
            }
        }

        // Vérifier si le streak actuel est toujours en cours (aujourd'hui ou hier)
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let lastDay = sorted.last ?? today
        if lastDay < yesterday {
            current = 0 // Streak rompu
        } else {
            // Recalculer le streak depuis aujourd'hui en remontant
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
                // Lignes horizontales de référence
                ForEach([1.0, 2.0, 3.0, 4.0, 5.0], id: \.self) { level in
                    let y = h - (level / maxC) * h
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: w, y: y))
                    }
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                }

                if count > 1 {
                    // Zone remplie sous la courbe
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
                    .fill(
                        LinearGradient(
                            colors: [ModernDesign.Colors.primary.opacity(0.3), ModernDesign.Colors.primary.opacity(0.02)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )

                    // Courbe principale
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
                        let point = dataPoints[i]
                        let x = w * CGFloat(i) / CGFloat(count - 1)
                        let y = h - (point.confidence / maxC) * h
                        Circle()
                            .fill(ModernDesign.Colors.primary)
                            .frame(width: 8, height: 8)
                            .position(x: x, y: y)
                    }
                } else if count == 1 {
                    // Un seul point
                    let y = h - (dataPoints[0].confidence / maxC) * h
                    Circle()
                        .fill(ModernDesign.Colors.primary)
                        .frame(width: 10, height: 10)
                        .position(x: w / 2, y: y)
                }

                // Labels axe Y (gauche)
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

    private let calendar = Calendar.current
    private let columns = 12 // semaines

    var body: some View {
        let grid = buildGrid()

        VStack(alignment: .leading, spacing: 4) {
            // Jours de la semaine (L M M J V S D)
            HStack(spacing: 4) {
                Text("").frame(width: 20)
                ForEach(0..<columns, id: \.self) { _ in
                    Spacer()
                }
            }

            let days = ["L", "M", "M", "J", "V", "S", "D"]
            HStack(alignment: .top, spacing: 4) {
                // Labels jours
                VStack(spacing: 4) {
                    ForEach(days, id: \.self) { d in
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
                Text("Moins")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                ForEach([0, 1, 2, 3, 4], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(heatmapColor(for: level))
                        .frame(width: 12, height: 12)
                }
                Text("Plus")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)
        }
    }

    private func buildGrid() -> [[Int]] {
        // On part d'aujourd'hui et on remonte 12 semaines
        let today = calendar.startOfDay(for: Date())

        // Compter les sessions par jour
        var countByDay: [Date: Int] = [:]
        for session in sessions {
            let day = calendar.startOfDay(for: session.scheduledDate)
            countByDay[day, default: 0] += 1
        }

        // Trouver le début (lundi de la semaine il y a 12 semaines)
        let weekday = calendar.component(.weekday, from: today)
        let daysToMonday = (weekday + 5) % 7 // ISO: lundi = 0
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
        case -1: return Color.clear // futur
        case 0: return Color(.systemGray5)
        case 1: return ModernDesign.Colors.primary.opacity(0.3)
        case 2: return ModernDesign.Colors.primary.opacity(0.55)
        case 3: return ModernDesign.Colors.primary.opacity(0.75)
        default: return ModernDesign.Colors.primary
        }
    }
}

// MARK: - Barre par catégorie
struct CategoryBar: View {
    let item: AdvancedStatsView.CategoryStat
    let total: Int

    private var ratio: CGFloat {
        total > 0 ? CGFloat(item.count) / CGFloat(total) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.displayName)
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Text("\(item.count) session\(item.count > 1 ? "s" : "")")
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
                        .fill(
                            LinearGradient(
                                colors: [ModernDesign.Colors.primary, ModernDesign.Colors.accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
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
    let color: Color

    var body: some View {
        VStack(spacing: ModernDesign.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(days)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                Text("j")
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