//
//  HelpManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 17/02/2026.
//


//
//  HelpSystem.swift
//  Planning Médecine
//

import SwiftUI

// MARK: - Gestionnaire du système d'aide
class HelpManager: ObservableObject {
    static let shared = HelpManager()
    
    @Published var hasSeenTour: Bool
    @Published var showingHelpTip: HelpTip?
    
    private let hasSeenTourKey = "hasSeenAppTour"
    
    private init() {
        hasSeenTour = UserDefaults.standard.bool(forKey: hasSeenTourKey)
    }
    
    func markTourAsSeen() {
        hasSeenTour = true
        UserDefaults.standard.set(true, forKey: hasSeenTourKey)
    }
    
    func resetTour() {
        hasSeenTour = false
        UserDefaults.standard.set(false, forKey: hasSeenTourKey)
    }
    
    func showTip(_ tip: HelpTip) {
        showingHelpTip = tip
    }
}

// MARK: - Définition des tips d'aide
enum HelpTip: String, CaseIterable, Identifiable {
    var id: String { rawValue }
    
    // Vue Aujourd'hui
    case todayOverview
    case sessionCard
    case floatingTimer
    
    // Vue Planning
    case planningCalendar
    case monthlyView
    
    // Vue Sujets
    case addSubject
    case subjectHistory
    case categoryManager
    
    // Vue Stats
    case advancedStats
    case confidenceChart
    case heatmap
    
    // Paramètres
    case jMethod
    case notifications
    case cloudSync
    case removeAds
    
    // Timer
    case pomodoroMode
    case timerControls
    
    var title: String {
        L("help.\(rawValue).title")
    }
    
    var description: String {
        L("help.\(rawValue).description")
    }
    
    var icon: String {
        switch self {
        case .todayOverview:     return "clock.fill"
        case .sessionCard:       return "checkmark.circle.fill"
        case .floatingTimer:     return "timer"
        case .planningCalendar:  return "calendar"
        case .monthlyView:       return "calendar.badge.clock"
        case .addSubject:        return "plus.circle.fill"
        case .subjectHistory:    return "clock.arrow.circlepath"
        case .categoryManager:   return "folder.fill"
        case .advancedStats:     return "chart.bar.fill"
        case .confidenceChart:   return "waveform.path.ecg"
        case .heatmap:           return "calendar.badge.clock"
        case .jMethod:           return "calendar.badge.clock"
        case .notifications:     return "bell.fill"
        case .cloudSync:         return "icloud.fill"
        case .removeAds:         return "sparkles"
        case .pomodoroMode:      return "brain.head.profile"
        case .timerControls:     return "play.fill"
        }
    }
}

// MARK: - Vue d'aide globale (overlay modal)
struct HelpOverlayView: View {
    @ObservedObject var helpManager = HelpManager.shared
    
    var body: some View {
        ZStack {
            if let tip = helpManager.showingHelpTip {
                // Fond semi-transparent
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring()) {
                            helpManager.showingHelpTip = nil
                        }
                    }
                
                // Carte d'aide
                VStack(spacing: 0) {
                    Spacer()
                    
                    HelpTipCard(tip: tip) {
                        withAnimation(.spring()) {
                            helpManager.showingHelpTip = nil
                        }
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    .padding(.bottom, 100)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.spring(), value: helpManager.showingHelpTip)
    }
}

// MARK: - Carte d'info bulle
struct HelpTipCard: View {
    let tip: HelpTip
    let onDismiss: () -> Void
    
    var body: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                // Header
                HStack(spacing: ModernDesign.Spacing.sm) {
                    ZStack {
                        Circle()
                            .fill(ModernDesign.Colors.primary.opacity(0.15))
                            .frame(width: 44, height: 44)
                        Image(systemName: tip.icon)
                            .font(.system(size: 20))
                            .foregroundColor(ModernDesign.Colors.primary)
                    }
                    
                    Text(tip.title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.secondary)
                    }
                }
                
                // Description
                Text(tip.description)
                    .font(.system(size: 15))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                
                // Bouton compris
                Button {
                    onDismiss()
                } label: {
                    Text(L("help.got_it"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(ModernDesign.Colors.primary)
                        .cornerRadius(ModernDesign.CornerRadius.sm)
                }
            }
        }
    }
}

// MARK: - Bouton d'aide (à placer à côté des éléments)
struct HelpButton: View {
    let tip: HelpTip
    var size: CGFloat = 20
    
    var body: some View {
        Button {
            HelpManager.shared.showTip(tip)
        } label: {
            Image(systemName: "questionmark.circle.fill")
                .font(.system(size: size))
                .foregroundColor(ModernDesign.Colors.primary.opacity(0.7))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Section d'aide complète dans Paramètres
struct HelpCenterView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject private var languageManager = LanguageManager.shared
    
    let helpCategories: [(String, [HelpTip])] = [
        ("help.category.basics", [.todayOverview, .sessionCard, .addSubject]),
        ("help.category.planning", [.planningCalendar, .monthlyView, .jMethod]),
        ("help.category.advanced", [.subjectHistory, .advancedStats, .pomodoroMode]),
        ("help.category.settings", [.notifications, .cloudSync, .removeAds])
    ]
    
    var body: some View {
        ZStack {
            NavigationView {
                ScrollView {
                    VStack(spacing: ModernDesign.Spacing.lg) {
                        
                        // Header
                        VStack(spacing: ModernDesign.Spacing.sm) {
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(
                                        colors: [ModernDesign.Colors.primary.opacity(0.2),
                                                 ModernDesign.Colors.primary.opacity(0.1)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ))
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: "questionmark.circle.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(ModernDesign.Colors.primary)
                            }
                            
                            Text(L("help.center.title"))
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                            
                            Text(L("help.center.subtitle"))
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, ModernDesign.Spacing.lg)
                        
                        // Catégories d'aide
                        ForEach(helpCategories, id: \.0) { category in
                            VStack(alignment: .leading, spacing: ModernDesign.Spacing.md) {
                                Text(L(category.0))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                    .padding(.horizontal, ModernDesign.Spacing.lg)
                                
                                VStack(spacing: ModernDesign.Spacing.sm) {
                                    ForEach(category.1) { tip in
                                        HelpItemRow(tip: tip)
                                    }
                                }
                            }
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                }
                .navigationTitle(L("help.center.title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            
            // ✅ AJOUT : Overlay d'aide local pour cette vue
            HelpOverlayView()
                .zIndex(999)
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in }
    }
    
    struct HelpItemRow: View {
        let tip: HelpTip
        
        var body: some View {
            Button {
                HelpManager.shared.showTip(tip)
            } label: {
                ModernCard {
                    HStack(spacing: ModernDesign.Spacing.md) {
                        ZStack {
                            Circle()
                                .fill(ModernDesign.Colors.primary.opacity(0.12))
                                .frame(width: 44, height: 44)
                            Image(systemName: tip.icon)
                                .font(.system(size: 18))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tip.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.primary)
                            Text(tip.description)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}
