//
//  PadSidebarView.swift
//  Planning Médecine
//
//  Rail de navigation iPad. Pilote le même `selectedTab` que la barre
//  d'onglets iPhone : aucune logique de navigation n'est dupliquée.
//

import SwiftUI

struct PadSidebarView: View {
    @Binding var selectedTab: Int

    private let items: [(icon: String, titleKey: String, tab: Int)] = [
        ("house.fill", "tab.today", 0),
        ("calendar", "tab.planning", 1),
        ("book", "tab.subjects", 2),
        ("chart.bar", "tab.stats", 3),
        ("gearshape", "tab.settings", 4)
    ]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(items, id: \.tab) { item in
                PadSidebarButton(
                    icon: item.icon,
                    title: L(item.titleKey),
                    isSelected: selectedTab == item.tab
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selectedTab = item.tab
                    }
                }
            }

            Spacer()
        }
        .padding(.top, 24)
        .frame(width: PadTheme.sidebarWidth)
        // Fond opaque + ombre, et non un matériau translucide : sur le fond clair
        // de l'app, le rail se confondait avec la page et devenait invisible.
        .background(Color(.systemBackground))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.primary.opacity(0.12))
                .frame(width: 1)
        }
        .shadow(color: .black.opacity(0.08), radius: 8, x: 2, y: 0)
        .ignoresSafeArea(edges: .bottom)
        .zIndex(1)
    }
}

private struct PadSidebarButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? PadTheme.accent : .secondary)
                    .frame(width: 44, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected ? PadTheme.accentSoft : .clear)
                    )

                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? PadTheme.accent : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
