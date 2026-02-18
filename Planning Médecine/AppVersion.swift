//
//  AppVersion.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 26/11/2025.
//


import Foundation

/// Helper pour récupérer les informations de version de l'app
struct AppVersion {
    
    /// Version courte (ex: "1.4")
    static var shortVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }
    
    /// Build number (ex: "42")
    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "Unknown"
    }
    
    /// Version complète (ex: "1.4 (42)")
    static var fullVersion: String {
        return "\(shortVersion) (\(buildNumber))"
    }
    
    /// Nom de l'app
    static var appName: String {
        Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ??
        Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "Unknown"
    }
}