//
//  AnnouncementBannerView.swift
//  Planning Médecine
//
//  Bandeau affichant l'annonce publique (AnnouncementManager). Apparaît en bas
//  de l'écran, par-dessus le contenu, et se ferme d'un bouton ou d'un tap.
//

import SwiftUI

struct AnnouncementBannerView: View {
    let announcement: AppAnnouncement
    let onDismiss: () -> Void

    var body: some View {
        VStack {
            Spacer()

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "megaphone.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(
                        Circle().fill(Color.white.opacity(0.2))
                    )

                VStack(alignment: .leading, spacing: 3) {
                    if let title = announcement.title {
                        Text(title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }

                    Text(announcement.message)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.95))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Button(action: dismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.white.opacity(0.15)))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("alert.close"))
            }
            .padding(16)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.20, green: 0.55, blue: 0.98),
                        Color(red: 0.45, green: 0.35, blue: 0.90)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 6)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func dismiss() {
        withAnimation(.easeInOut(duration: 0.25)) {
            onDismiss()
        }
    }
}
