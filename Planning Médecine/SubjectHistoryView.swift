//
//  SubjectHistoryView.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 17/02/2026.
//


//
//  SubjectHistoryView.swift
//  Planning Médecine
//

import SwiftUI

// MARK: - Vue principale de l'historique d'un sujet
struct SubjectHistoryView: View {
    let subject: Subject
    @EnvironmentObject var revisionManager: RevisionManager
    @Environment(\.dismiss) var dismiss
    @ObservedObject private var languageManager = LanguageManager.shared

    // Sessions complétées pour ce sujet, triées de la plus récente à la plus ancienne
    var completedSessions: [RevisionSession] {
        revisionManager.sessions
            .filter { $0.subjectId == subject.id && $0.completed }
            .sorted { $0.scheduledDate > $1.scheduledDate }
    }

    var averageConfidence: Double {
        let confs = completedSessions.compactMap { $0.confidence }
        guard !confs.isEmpty else { return 0 }
        return Double(confs.reduce(0, +)) / Double(confs.count)
    }

    var totalTime: Int {
        completedSessions.compactMap { $0.actualDuration }.reduce(0, +)
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: ModernDesign.Spacing.lg) {

                        // Carte résumé du sujet
                        subjectSummaryCard

                        // Statistiques rapides
                        if !completedSessions.isEmpty {
                            quickStatsRow
                        }

                        // Liste des sessions
                        sessionsSection
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.top, ModernDesign.Spacing.lg)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(L("history.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 20))
                    }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in }
    }

    // MARK: - Carte résumé du sujet
    private var subjectSummaryCard: some View {
        ModernCard {
            HStack(spacing: ModernDesign.Spacing.md) {
                // Icône matière
                ZStack {
                    Circle()
                        .fill(difficultyGradient(subject.difficulty))
                        .frame(width: 56, height: 56)
                    Image(systemName: categoryIcon(subject.category))
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                    Text(subject.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)

                    Text(CategoryManager.displayName(for: subject.category))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(ModernDesign.Colors.primary)

                    // Difficulté en étoiles
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { level in
                            Image(systemName: level <= subject.difficulty ? "star.fill" : "star")
                                .font(.system(size: 10))
                                .foregroundColor(level <= subject.difficulty
                                    ? ModernDesign.Colors.warning
                                    : Color.secondary.opacity(0.3))
                        }
                    }
                }

                Spacer()

                // Badge statut
                VStack(spacing: 4) {
                    Image(systemName: subject.isCompleted ? "checkmark.seal.fill" : "clock.fill")
                        .font(.system(size: 22))
                        .foregroundColor(subject.isCompleted
                            ? ModernDesign.Colors.success
                            : ModernDesign.Colors.warning)
                    Text(subject.isCompleted
                        ? L("history.status.completed")
                        : L("history.status.in_progress"))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    // MARK: - Stats rapides (3 chiffres clés)
    private var quickStatsRow: some View {
        HStack(spacing: ModernDesign.Spacing.sm) {
            QuickStatBadge(
                icon: "checkmark.circle.fill",
                value: "\(completedSessions.count)",
                label: L("history.stats.sessions"),
                color: ModernDesign.Colors.success
            )
            QuickStatBadge(
                icon: "clock.fill",
                value: formatTime(totalTime),
                label: L("history.stats.total_time"),
                color: ModernDesign.Colors.primary
            )
            QuickStatBadge(
                icon: "star.fill",
                value: averageConfidence > 0
                    ? String(format: "%.1f", averageConfidence)
                    : "-",
                label: L("history.stats.avg_confidence"),
                color: ModernDesign.Colors.warning
            )
        }
    }

    // MARK: - Section liste des sessions
    private var sessionsSection: some View {
        VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
            Text(L("history.sessions_title"))
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.primary)

            if completedSessions.isEmpty {
                ModernCard {
                    VStack(spacing: ModernDesign.Spacing.md) {
                        Image(systemName: "tray")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text(L("history.empty"))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, ModernDesign.Spacing.xl)
                }
            } else {
                LazyVStack(spacing: ModernDesign.Spacing.md) {
                    ForEach(completedSessions) { session in
                        SessionHistoryCard(session: session)
                    }
                }
            }
        }
    }

    // MARK: - Helpers
    private func formatTime(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 { return "\(h)h\(m)m" }
        return "\(m)m"
    }

    private func difficultyGradient(_ difficulty: Int) -> LinearGradient {
        switch difficulty {
        case 1: return LinearGradient(colors: [.green, .mint], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 2: return LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 3: return LinearGradient(colors: [.orange, .yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
        case 4: return LinearGradient(colors: [.red, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        default: return LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private func categoryIcon(_ category: String) -> String {
        switch category {
        case "anatomy":      return "figure.stand"
        case "physiology":   return "heart.fill"
        case "biochemistry": return "drop.fill"
        case "biophysics":   return "atom"
        case "biostatistics":return "chart.bar.fill"
        default:             return "book.fill"
        }
    }
}

// MARK: - Carte d'une session dans l'historique
struct SessionHistoryCard: View {
    let session: RevisionSession
    @State private var isExpanded = false

    var hasNotes: Bool {
        !session.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: 0) {

                // Ligne principale (toujours visible)
                Button {
                    if hasNotes {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isExpanded.toggle()
                        }
                    }
                } label: {
                    HStack(spacing: ModernDesign.Spacing.md) {

                        // Indicateur J+
                        VStack(spacing: 2) {
                            Text("J+")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                            Text("\(session.jDay >= 0 ? session.jDay : 0)")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        .frame(width: 44, height: 44)
                        .background(jDayColor(session.jDay))
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                        // Infos centrales
                        VStack(alignment: .leading, spacing: 4) {
                            Text(formatDate(session.scheduledDate))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.primary)

                            HStack(spacing: ModernDesign.Spacing.sm) {
                                // Durée
                                if let duration = session.actualDuration, duration > 0 {
                                    Label("\(duration) min", systemImage: "clock")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }

                                // Confiance
                                if let confidence = session.confidence {
                                    HStack(spacing: 2) {
                                        ForEach(1...5, id: \.self) { level in
                                            Image(systemName: level <= confidence ? "star.fill" : "star")
                                                .font(.system(size: 9))
                                                .foregroundColor(level <= confidence
                                                    ? ModernDesign.Colors.warning
                                                    : Color.secondary.opacity(0.3))
                                        }
                                    }
                                }
                            }
                        }

                        Spacer()

                        // Chevron si notes
                        if hasNotes {
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(ModernDesign.Colors.success)
                                .font(.system(size: 18))
                        }
                    }
                }
                .buttonStyle(PlainButtonStyle())

                // Notes dépliables
                if isExpanded && hasNotes {
                    Divider()
                        .padding(.vertical, ModernDesign.Spacing.sm)

                    HStack(alignment: .top, spacing: ModernDesign.Spacing.sm) {
                        Image(systemName: "note.text")
                            .font(.system(size: 14))
                            .foregroundColor(ModernDesign.Colors.primary)
                            .padding(.top, 1)

                        Text(session.notes)
                            .font(.system(size: 14))
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    // MARK: - Helpers
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    private func jDayColor(_ jDay: Int) -> Color {
        switch jDay {
        case 1:   return ModernDesign.Colors.primary
        case 7:   return ModernDesign.Colors.warning
        case 30:  return .purple
        case 90:  return ModernDesign.Colors.danger
        case 365: return ModernDesign.Colors.success
        default:  return .gray
        }
    }
}

// MARK: - Badge statistique compact
struct QuickStatBadge: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        ModernCard(padding: ModernDesign.Spacing.sm) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(color)
                Text(value)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
    }
}