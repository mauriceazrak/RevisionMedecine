//
//  PadSubjectsView.swift
//  Planning Médecine
//
//  Cours iPad : compteur de cours en cours, filtres par matière, liste
//  détaillée avec progression. Toutes les actions de la vue iPhone sont
//  conservées (recherche, ajout, gestion des matières, historique, édition,
//  bascule terminé/en cours), regroupées dans le menu « … » de chaque ligne.
//

import SwiftUI

struct PadSubjectsView: View {
    @EnvironmentObject var revisionManager: RevisionManager

    @State private var searchText = ""
    @State private var selectedCategory: String?   // nil = toutes les matières
    @State private var showingAddSubject = false
    @State private var showingCategoriesManager = false
    @State private var timerSubject: Subject?
    @State private var showTimer = false

    /// Matières réellement utilisées par au moins un cours : inutile de proposer
    /// un filtre qui ne renverrait rien.
    private var usedCategories: [String] {
        var seen: [String] = []
        for subject in revisionManager.subjects where !seen.contains(subject.category) {
            seen.append(subject.category)
        }
        return seen
    }

    private var filteredSubjects: [Subject] {
        revisionManager.subjects.filter { subject in
            let matchesCategory = selectedCategory == nil || subject.category == selectedCategory
            guard matchesCategory else { return false }

            guard !searchText.isEmpty else { return true }
            return subject.name.localizedCaseInsensitiveContains(searchText)
                || CategoryManager.displayName(for: subject.category).localizedCaseInsensitiveContains(searchText)
        }
    }

    private var inProgressCount: Int {
        revisionManager.subjects.filter { !$0.isCompleted }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PadTheme.sectionSpacing) {
                header

                searchAndFilters

                subjectsList

                PadDailyTipCard(
                    titleKey: "pad.subjects.tip_title",
                    tipPrefix: "pad.subjects.tip",
                    icon: "star.fill",
                    illustration: "lightbulb.fill"
                )
            }
            .frame(maxWidth: PadTheme.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.horizontal, PadTheme.pageMargin)
            .padding(.vertical, PadTheme.pageMargin)
        }
        .sheet(isPresented: $showingAddSubject) {
            ModernAddSubjectView()
                .environmentObject(revisionManager)
        }
        .sheet(isPresented: $showingCategoriesManager) {
            ModernCategoriesManagerView()
                .environmentObject(revisionManager)
        }
        .sheet(isPresented: $showTimer) {
            RevisionTimerView(subject: timerSubject)
        }
    }

    // MARK: - En-tête

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Text(L("subjects.title"))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    HelpButton(tip: .todayOverview, size: 22)
                }

                Text(L("subjects.subtitle"))
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Spacer()

            inProgressCard
        }
    }

    /// Carte « N cours en cours ». Le chevron ouvre l'ajout d'un cours.
    private var inProgressCard: some View {
        Button {
            showingAddSubject = true
        } label: {
            PadCard(padding: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "book.fill")
                        .font(.system(size: 18))
                        .foregroundColor(PadTheme.accent)
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(PadTheme.accentSoft)
                        )

                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(inProgressCount)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text(L("pad.subjects.in_progress_count"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(.leading, 8)
                }
            }
            .fixedSize()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recherche et filtres

    private var searchAndFilters: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)

                    TextField(L("subjects.search.placeholder"), text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15))

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(PadTheme.card)
                        .overlay(Capsule().stroke(PadTheme.hairline, lineWidth: 1))
                )
                .frame(maxWidth: 340)

                Spacer()

                // Gestion des matières, conservée depuis la vue iPhone.
                Button {
                    showingCategoriesManager = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.fill")
                        Text(L("subjects.categories_button"))
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(PadTheme.card)
                            .overlay(Capsule().stroke(PadTheme.hairline, lineWidth: 1))
                    )
                }
                .buttonStyle(.plain)

                Button {
                    showingAddSubject = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                        Text(L("subjects.add_button"))
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(PadTheme.accent))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    filterChip(title: L("pad.subjects.all"), key: nil)

                    ForEach(usedCategories, id: \.self) { key in
                        filterChip(title: CategoryManager.displayName(for: key), key: key)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func filterChip(title: String, key: String?) -> some View {
        let isSelected = selectedCategory == key

        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedCategory = key
            }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .white : .secondary)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(
                    Capsule()
                        .fill(isSelected ? PadTheme.accent : PadTheme.card)
                        .overlay(
                            Capsule().stroke(isSelected ? .clear : PadTheme.hairline, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Liste des cours

    private var subjectsList: some View {
        VStack(spacing: PadTheme.gutter) {
            if filteredSubjects.isEmpty {
                PadCard(padding: 32) {
                    VStack(spacing: 10) {
                        Image(systemName: searchText.isEmpty ? "book" : "magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary.opacity(0.5))

                        Text(searchText.isEmpty
                             ? L("pad.subjects.empty")
                             : L("subjects.search.no_results"))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                ForEach(filteredSubjects) { subject in
                    PadSubjectRow(subject: subject) {
                        timerSubject = subject
                        showTimer = true
                    }
                }
            }
        }
    }
}

// MARK: - Ligne d'un cours

struct PadSubjectRow: View {
    let subject: Subject
    let onContinue: () -> Void

    @EnvironmentObject var revisionManager: RevisionManager
    @State private var showingEdit = false
    @State private var showingHistory = false

    private var accent: Color {
        SubjectStyle.color(for: subject.category)
    }

    var body: some View {
        let progress = revisionManager.progress(for: subject)
        let ratio = revisionManager.progressRatio(for: subject)

        PadCard {
            HStack(spacing: 18) {
                Image(systemName: SubjectStyle.icon(for: subject.category))
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(accent)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(accent.opacity(0.12)))

                VStack(alignment: .leading, spacing: 8) {
                    Text(subject.name)
                        .font(.system(size: 17, weight: .semibold))
                        .strikethrough(subject.isCompleted)
                        .foregroundColor(subject.isCompleted ? .secondary : .primary)

                    Text(CategoryManager.displayName(for: subject.category))
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)

                    HStack(spacing: 12) {
                        PadProgressBar(ratio: ratio, color: accent)
                            .frame(maxWidth: 280)

                        Text("\(Int((ratio * 100).rounded()))%")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(accent)
                    }
                }

                Spacer(minLength: 0)

                VStack(spacing: 6) {
                    Button(action: onContinue) {
                        Text(L("pad.subjects.continue"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 110)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(accent)
                            )
                    }
                    .buttonStyle(.plain)

                    // Étape atteinte dans la méthode des J, à la place du « Chapitre X ».
                    Text(String(format: L("pad.today.revisions_count"), progress.done, progress.total))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(accent)
                }

                menu
            }
        }
        .opacity(subject.isCompleted ? 0.7 : 1.0)
        .sheet(isPresented: $showingEdit) {
            ModernEditSubjectView(subject: subject)
                .environmentObject(revisionManager)
        }
        .sheet(isPresented: $showingHistory) {
            SubjectHistoryView(subject: subject)
                .environmentObject(revisionManager)
        }
    }

    private var menu: some View {
        Menu {
            Button {
                showingEdit = true
            } label: {
                Label(L("common.edit"), systemImage: "pencil")
            }

            Button {
                showingHistory = true
            } label: {
                Label(L("history.title"), systemImage: "clock.arrow.circlepath")
            }

            Button {
                withAnimation(.spring()) {
                    revisionManager.toggleSubjectCompletion(subject)
                }
            } label: {
                Label(
                    subject.isCompleted ? L("pad.subjects.reopen") : L("pad.subjects.mark_done"),
                    systemImage: subject.isCompleted ? "arrow.uturn.backward" : "checkmark.circle"
                )
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.secondary)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}
