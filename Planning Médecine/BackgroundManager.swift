import Foundation
import SwiftUI

// MARK: - Background Manager
class BackgroundManager: ObservableObject {
    static let shared = BackgroundManager()
    
    @Published var currentBackground: BackgroundType = .default
    
    private init() {
        loadBackground()
    }
    
    enum BackgroundType: String, CaseIterable {
        case `default` = "default"
        case oceanBreeze = "ocean_breeze"
        case softPink = "soft_pink"
        case lavenderMist = "lavender_mist"
        case mintFresh = "mint_fresh"
        case sunsetGlow = "sunset_glow"
        case peachDream = "peach_dream"
        
        var displayName: String {
            switch self {
            case .default: return L("background.default")
            case .oceanBreeze: return L("background.ocean_breeze")
            case .softPink: return L("background.soft_pink")
            case .lavenderMist: return L("background.lavender_mist")
            case .mintFresh: return L("background.mint_fresh")
            case .sunsetGlow: return L("background.sunset_glow")
            case .peachDream: return L("background.peach_dream")
            }
        }
        
        var gradient: LinearGradient {
            switch self {
            case .default:
                return LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemBackground).opacity(0.8),
                        Color(.secondarySystemBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .oceanBreeze:
                return LinearGradient(
                    colors: [
                        Color(red: 0.94, green: 0.98, blue: 1.0),
                        Color(red: 0.88, green: 0.95, blue: 0.98),
                        Color(red: 0.90, green: 0.96, blue: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .softPink:
                return LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.95, blue: 0.96),
                        Color(red: 0.98, green: 0.92, blue: 0.94),
                        Color(red: 1.0, green: 0.94, blue: 0.98)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .lavenderMist:
                return LinearGradient(
                    colors: [
                        Color(red: 0.96, green: 0.94, blue: 1.0),
                        Color(red: 0.93, green: 0.90, blue: 0.98),
                        Color(red: 0.95, green: 0.92, blue: 1.0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .mintFresh:
                return LinearGradient(
                    colors: [
                        Color(red: 0.94, green: 1.0, blue: 0.96),
                        Color(red: 0.90, green: 0.98, blue: 0.93),
                        Color(red: 0.92, green: 1.0, blue: 0.95)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .sunsetGlow:
                return LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.96, blue: 0.90),
                        Color(red: 0.98, green: 0.93, blue: 0.88),
                        Color(red: 1.0, green: 0.95, blue: 0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .peachDream:
                return LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.94, blue: 0.90),
                        Color(red: 0.98, green: 0.91, blue: 0.88),
                        Color(red: 1.0, green: 0.93, blue: 0.89)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        
        var previewColor: Color {
            switch self {
            case .default: return Color(.systemGray5)
            case .oceanBreeze: return Color(red: 0.88, green: 0.95, blue: 0.98)
            case .softPink: return Color(red: 0.98, green: 0.92, blue: 0.94)
            case .lavenderMist: return Color(red: 0.93, green: 0.90, blue: 0.98)
            case .mintFresh: return Color(red: 0.90, green: 0.98, blue: 0.93)
            case .sunsetGlow: return Color(red: 0.98, green: 0.93, blue: 0.88)
            case .peachDream: return Color(red: 0.98, green: 0.91, blue: 0.88)
            }
        }
    }
    
    func setBackground(_ background: BackgroundType) {
        currentBackground = background
        saveBackground()
    }
    
    private func saveBackground() {
        UserDefaults.standard.set(currentBackground.rawValue, forKey: "selectedBackground")
    }
    
    private func loadBackground() {
        if let saved = UserDefaults.standard.string(forKey: "selectedBackground"),
           let background = BackgroundType(rawValue: saved) {
            currentBackground = background
        }
    }
}

// MARK: - Background View Component
struct AppBackground: View {
    @EnvironmentObject var backgroundManager: BackgroundManager
    
    var body: some View {
        backgroundManager.currentBackground.gradient
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: backgroundManager.currentBackground)
    }
}