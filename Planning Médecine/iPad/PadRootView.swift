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
                // La largeur restante, une fois le rail déduit, pilote le nombre
                // de colonnes des grilles. Mesurée en arrière-plan pour ne pas
                // contraindre la mise en page pendant les rotations.
                .padMeasuredWidth()
                .padSwipeNavigation(selectedTab: $selectedTab)

                // Bannière AdMob conservée, comme sur iPhone.
                ConditionalBannerView()
            }
        }
    }
}
