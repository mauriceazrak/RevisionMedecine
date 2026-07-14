//
//  SplashScreenView.swift
//  Planning Médecine
//

import SwiftUI

struct SplashScreenView: View {
    var onComplete: () -> Void

    /// Fond de l'illustration, pour que les bords se fondent dedans.
    private let toile = Color(hex: "FCFBFE")

    /// L'illustration est au format iPhone (ratio 0,46). Sur iPad elle est donc
    /// zoomée pour couvrir la largeur et se retrouve rognée en haut et en bas :
    /// c'est assumé en attendant une illustration dédiée à l'iPad.
    private var estPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    var body: some View {
        // Les tailles sont posées explicitement : `ignoresSafeArea()` appliqué
        // après un `scaledToFit()` laissait l'image reprendre toute la largeur
        // et redevenir rognée.
        GeometryReader { geo in
            ZStack {
                toile

                Image("SplashLogo")
                    .resizable()
                    .aspectRatio(contentMode: estPad ? .fill : .fit)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .onAppear {
            // Fermer le splash après 3 secondes
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                onComplete()
            }
        }
    }
}

// MARK: - Extension pour les couleurs hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
