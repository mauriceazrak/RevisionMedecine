//
//  PadSettingsView.swift
//  Planning Médecine
//
//  Paramètres iPad : sections groupées en cartes, lignes icône + titre +
//  sous-titre, valeur à droite. Chaque réglage de la vue iPhone est repris,
//  y compris les récompenses par pub et les options de confidentialité.
//

import SwiftUI

struct PadSettingsView: View {
    @EnvironmentObject var revisionManager: RevisionManager
    @EnvironmentObject var languageManager: LanguageManager
    @EnvironmentObject var notificationManager: NotificationManager
    @EnvironmentObject var backgroundManager: BackgroundManager

    @ObservedObject private var purchaseManager = PurchaseManager.shared
    @ObservedObject private var rewardsManager = RewardsManager.shared
    @ObservedObject private var adMobManager = AdMobManager.shared
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isCompact: Bool { horizontalSizeClass == .compact }

    @State private var showingJMethodConfig = false
    @State private var showingCategoriesManager = false
    @State private var showingLanguageSelector = false
    @State private var showingBackgroundSettings = false
    @State private var showingCloudSettings = false
    @State private var showingRemoveAds = false
    @State private var showingThemeSelector = false
    @State private var showingHelpCenter = false
    @State private var showingResetAlert = false
    @State private var showRewardAdNotReady = false
    @State private var showingReminderTime = false

    /// Heure du rappel quotidien formatée selon la locale (ex. « 09:00 »).
    private var reminderTimeText: String {
        var components = DateComponents()
        components.hour = notificationManager.reminderHour
        components.minute = notificationManager.reminderMinute
        let date = Calendar.current.date(from: components) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    /// Reprise exacte de la vue iPhone : 24 h sans pub contre une pub récompensée.
    private func watchAdForAdFree() {
        guard let vc = ConsentManager.topViewController() else { return }
        let shown = adMobManager.showRewardedAd(from: vc) {
            DispatchQueue.main.async {
                RewardsManager.shared.grantAdFree24h()
            }
        }
        if !shown { showRewardAdNotReady = true }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PadTheme.sectionSpacing(isCompact)) {
                header

                studySection
                appearanceSection
                generalSection
                helpSection

                resetButton
            }
            .frame(maxWidth: isCompact ? .infinity : 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.horizontal, PadTheme.pageMargin(isCompact))
            .padding(.vertical, PadTheme.pageMargin(isCompact))
        }
        .sheet(isPresented: $showingReminderTime) { ReminderTimeSheet() }
        .sheet(isPresented: $showingJMethodConfig) { ModernJMethodConfigView() }
        .sheet(isPresented: $showingCategoriesManager) { ModernCategoriesManagerView() }
        .sheet(isPresented: $showingLanguageSelector) { LanguageSelectorView() }
        .sheet(isPresented: $showingBackgroundSettings) { BackgroundSettingsView() }
        .sheet(isPresented: $showingCloudSettings) { CloudKitSettingsView() }
        .sheet(isPresented: $showingRemoveAds) { RemoveAdsView() }
        .sheet(isPresented: $showingThemeSelector) { ThemeSelectorView() }
        .sheet(isPresented: $showingHelpCenter) { HelpCenterView() }
        .alert(L("alert.reset_data.title"), isPresented: $showingResetAlert) {
            Button(L("alert.reset"), role: .destructive) {
                revisionManager.resetAllData()
            }
            Button(L("alert.cancel"), role: .cancel) { }
        } message: {
            Text(L("alert.reset_data.message"))
        }
        .alert(L("reward.ad_not_ready.title"), isPresented: $showRewardAdNotReady) {
            Button(L("alert.ok"), role: .cancel) {}
        } message: {
            Text(L("reward.ad_not_ready.message"))
        }
    }

    // MARK: - En-tête

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L("settings.title"))
                .font(.system(size: isCompact ? 30 : 34, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            Text(L("settings.subtitle"))
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Préférences d'étude

    private var studySection: some View {
        PadSettingsSection(title: L("settings.configuration")) {
            PadSettingsToggleRow(
                icon: "bell.badge.fill",
                color: SubjectStyle.color(for: "anatomy"),
                title: L("settings.notifications"),
                subtitle: L("settings.notifications.subtitle"),
                isOn: Binding(
                    get: { notificationManager.notificationsEnabled },
                    set: { _ in notificationManager.toggleNotifications() }
                )
            )

            PadSettingsRow(
                icon: "clock.badge.fill",
                color: SubjectStyle.color(for: "physiology"),
                title: L("settings.reminder_time"),
                subtitle: L("settings.reminder_time.subtitle"),
                value: reminderTimeText
            ) {
                showingReminderTime = true
            }

            PadSettingsRow(
                icon: "calendar.badge.clock",
                color: SubjectStyle.color(for: "physiology"),
                title: L("settings.j_method"),
                subtitle: L("settings.j_method.subtitle"),
                value: intervalCountText(revisionManager.jMethodIntervals.count)
            ) {
                showingJMethodConfig = true
            }

            PadSettingsRow(
                icon: "folder.fill",
                color: SubjectStyle.color(for: "biochemistry"),
                title: L("settings.categories"),
                subtitle: L("settings.categories.subtitle"),
                value: categoryCountText(revisionManager.getAllCategories().count),
                isLast: true
            ) {
                showingCategoriesManager = true
            }
        }
    }

    // MARK: - Apparence

    private var appearanceSection: some View {
        PadSettingsSection(title: L("pad.settings.appearance")) {
            PadSettingsRow(
                icon: "paintpalette.fill",
                color: SubjectStyle.color(for: "anatomy"),
                title: L("theme.title"),
                subtitle: L("theme.subtitle"),
                value: ThemeManager.shared.currentTheme.displayName
            ) {
                showingThemeSelector = true
            }

            PadSettingsRow(
                icon: "paintbrush.fill",
                color: SubjectStyle.color(for: "custom"),
                title: L("settings.background"),
                subtitle: L("settings.background.subtitle"),
                value: backgroundManager.currentBackground.displayName,
                isLast: true
            ) {
                showingBackgroundSettings = true
            }
        }
    }

    // MARK: - Général

    private var generalSection: some View {
        PadSettingsSection(title: L("pad.settings.general")) {
            PadSettingsRow(
                icon: "icloud.fill",
                color: PadTheme.accent,
                title: L("settings.icloud"),
                subtitle: L("settings.icloud.subtitle")
            ) {
                showingCloudSettings = true
            }

            PadSettingsRow(
                icon: "globe",
                color: SubjectStyle.color(for: "biostatistics"),
                title: L("settings.language"),
                subtitle: L("settings.language.subtitle"),
                value: languageManager.currentLanguage.displayName
            ) {
                showingLanguageSelector = true
            }

            PadSettingsRow(
                icon: "sparkles",
                color: .orange,
                title: L("settings.remove_ads"),
                subtitle: L("settings.remove_ads.subtitle"),
                value: purchaseManager.hasRemovedAds ? L("removeads.purchased") : nil
            ) {
                showingRemoveAds = true
            }

            // 24 h sans pub par pub récompensée, réservé aux non-premium.
            if !purchaseManager.hasRemovedAds {
                PadSettingsRow(
                    icon: "play.rectangle.fill",
                    color: ModernDesign.Colors.success,
                    title: L("reward.adfree.title"),
                    subtitle: rewardsManager.isAdFreeActive
                        ? L("reward.adfree.active")
                        : L("reward.adfree.subtitle"),
                    value: rewardsManager.remaining(rewardsManager.adFreeUntil)
                ) {
                    if !rewardsManager.isAdFreeActive {
                        watchAdForAdFree()
                    }
                }
            }

            PadSettingsRow(
                icon: "info.circle.fill",
                color: .secondary,
                title: L("settings.version"),
                subtitle: AppVersion.shortVersion,
                showsChevron: false,
                isLast: true
            ) {}
        }
    }

    // MARK: - Aide et informations

    private var helpSection: some View {
        PadSettingsSection(title: L("help.section.title")) {
            PadSettingsRow(
                icon: "questionmark.circle.fill",
                color: PadTheme.accent,
                title: L("help.center.title"),
                subtitle: L("help.center.subtitle")
            ) {
                showingHelpCenter = true
            }

            PadSettingsRow(
                icon: "sparkles",
                color: .orange,
                title: L("settings.release_notes"),
                subtitle: L("settings.release_notes.subtitle"),
                isLast: !ConsentManager.shared.isPrivacyOptionsRequired
            ) {
                ReleaseNotesManager.shared.forceShow()
            }

            // Obligatoire dans l'UE : rouvrir ses choix de consentement.
            if ConsentManager.shared.isPrivacyOptionsRequired {
                PadSettingsRow(
                    icon: "hand.raised.fill",
                    color: .secondary,
                    title: L("settings.privacy"),
                    subtitle: L("settings.privacy.subtitle"),
                    isLast: true
                ) {
                    if let vc = ConsentManager.topViewController() {
                        ConsentManager.shared.presentPrivacyOptions(from: vc)
                    }
                }
            }
        }
    }

    // MARK: - Action destructive

    private var resetButton: some View {
        Group {
            Button {
                showingResetAlert = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise")
                    Text(L("settings.reset"))
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(ModernDesign.Colors.danger)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(ModernDesign.Colors.danger.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(ModernDesign.Colors.danger.opacity(0.25), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Libellés

    private func categoryCountText(_ count: Int) -> String {
        count <= 1
            ? "\(count) " + L("categories.count.singular")
            : "\(count) " + L("categories.count.plural")
    }

    private func intervalCountText(_ count: Int) -> String {
        count <= 1
            ? "\(count) " + L("jmethod.interval.singular")
            : "\(count) " + L("jmethod.interval.plural")
    }
}

// MARK: - Section

struct PadSettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content
            }
            .background(PadTheme.card, in: RoundedRectangle(cornerRadius: PadTheme.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: PadTheme.cardRadius, style: .continuous)
                    .stroke(PadTheme.hairline, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 3)
        }
    }
}

// MARK: - Ligne standard

struct PadSettingsRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    var value: String? = nil
    var showsChevron: Bool = true
    var isLast: Bool = false
    let action: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: 16) {
                    PadSettingsIcon(icon: icon, color: color)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)

                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    if let value, !value.isEmpty {
                        Text(value)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(color)
                    }

                    if showsChevron {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.secondary.opacity(0.6))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!showsChevron && value == nil)

            if !isLast {
                Divider().padding(.leading, 72)
            }
        }
    }
}

// MARK: - Ligne avec interrupteur

struct PadSettingsToggleRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var isLast: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                PadSettingsIcon(icon: icon, color: color)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Toggle("", isOn: $isOn)
                    .labelsHidden()
                    .tint(PadTheme.accent)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            if !isLast {
                Divider().padding(.leading, 72)
            }
        }
    }
}

// MARK: - Icône de réglage

struct PadSettingsIcon: View {
    let icon: String
    let color: Color

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .medium))
            .foregroundColor(color)
            .frame(width: 40, height: 40)
            .background(Circle().fill(color.opacity(0.12)))
    }
}

// MARK: - Choix de l'heure du rappel quotidien

struct ReminderTimeSheet: View {
    @EnvironmentObject var notificationManager: NotificationManager
    @Environment(\.dismiss) private var dismiss
    @State private var time = Date()

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                DatePicker(
                    L("settings.reminder_time"),
                    selection: $time,
                    displayedComponents: .hourAndMinute
                )
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding(.top, 12)

                Text(L("settings.reminder_time.subtitle"))
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()
            }
            .padding(.top, 24)
            .navigationTitle(L("settings.reminder_time"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("alert.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("common.done")) {
                        let c = Calendar.current.dateComponents([.hour, .minute], from: time)
                        notificationManager.setReminderTime(hour: c.hour ?? 9, minute: c.minute ?? 0)
                        dismiss()
                    }
                }
            }
            .onAppear {
                var c = DateComponents()
                c.hour = notificationManager.reminderHour
                c.minute = notificationManager.reminderMinute
                time = Calendar.current.date(from: c) ?? Date()
            }
        }
    }
}
