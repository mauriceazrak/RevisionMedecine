//
//  PadRootView.swift
//  Planning Médecine
//
//  Coquille iPad : rail latéral + contenu. Les onglets pas encore adaptés
//  affichent les vues iPhone existantes, inchangées.
//

import SwiftUI

struct PadRootView: View {
    @Binding var selectedTab: Int

    var body: some View {
        HStack(spacing: 0) {
            PadSidebarView(selectedTab: $selectedTab)

            VStack(spacing: 0) {
                Group {
                    switch selectedTab {
                    case 0: PadTodayView(selectedTab: $selectedTab)
                    case 1: PadPlanningView()
                    case 2: PadSubjectsView()
                    case 3: PadStatsView()
                    case 4: PadSettingsView()
                    default: PadTodayView(selectedTab: $selectedTab)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Bannière AdMob conservée, comme sur iPhone.
                ConditionalBannerView()
            }
        }
    }
}
