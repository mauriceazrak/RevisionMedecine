//
//  CategoryManager.swift
//  Planning Médecine
//
//  Created by Maurice AZRAK on 18/09/2025.
//

import Foundation

// MARK: - Category Management System
struct CategoryManager {
    
    // MARK: - Constants
    
    /// Clés constantes pour les catégories par défaut (invariables)
    static let defaultCategoryKeys = [
        "anatomy",
        "physiology",
        "biochemistry",
        "biophysics",
        "biostatistics"
    ]
    
    /// Clé pour la catégorie "Autre"
    static let otherCategoryKey = "other"
    
    // MARK: - Public Methods
    
    /// Obtient le nom localisé d'une catégorie à partir de sa clé
    /// - Parameter categoryKey: La clé de la catégorie
    /// - Returns: Le nom localisé de la catégorie
    static func displayName(for categoryKey: String) -> String {
        switch categoryKey {
        case "anatomy":
            return L("category.anatomy")
        case "physiology":
            return L("category.physiology")
        case "biochemistry":
            return L("category.biochemistry")
        case "biophysics":
            return L("category.biophysics")
        case "biostatistics":
            return L("category.biostatistics")
        case "other":
            return L("category.other")
        default:
            // Catégorie personnalisée, retourne le nom tel quel
            return categoryKey
        }
    }
    
    /// Obtient la clé d'une catégorie à partir de son nom affiché (pour migration et rétrocompatibilité)
    /// - Parameter displayName: Le nom affiché de la catégorie
    /// - Returns: La clé correspondante ou le nom original si aucune correspondance
    static func keyForDisplayName(_ displayName: String) -> String {
        // Utilise un dictionnaire pour un mapping efficace
        return translationMapping[displayName] ?? displayName
    }
    
    /// Vérifie si une clé correspond à une catégorie par défaut
    /// - Parameter categoryKey: La clé à vérifier
    /// - Returns: `true` si c'est une catégorie par défaut
    static func isDefaultCategory(_ categoryKey: String) -> Bool {
        return defaultCategoryKeys.contains(categoryKey) || categoryKey == otherCategoryKey
    }
    
    /// Obtient toutes les catégories par défaut avec leurs noms localisés
    /// - Returns: Array de tuples (clé, nom affiché)
    static func getDefaultCategoriesWithDisplayNames() -> [(key: String, displayName: String)] {
        return defaultCategoryKeys.map { key in
            (key: key, displayName: displayName(for: key))
        }
    }
    
    // MARK: - Private Properties
    
    /// Mapping de tous les noms traduits vers leurs clés pour la rétrocompatibilité
    private static let translationMapping: [String: String] = [
        // Français
        "Anatomie": "anatomy",
        "Physiologie": "physiology",
        "Biochimie": "biochemistry",
        "Biophysique": "biophysics",
        "Biostatistiques": "biostatistics",
        "Autre": "other",
        
        // Anglais
        "Anatomy": "anatomy",
        "Physiology": "physiology",
        "Biochemistry": "biochemistry",
        "Biophysics": "biophysics",
        "Biostatistics": "biostatistics",
        "Other": "other",
        
        // Italien
        "Anatomia": "anatomy",
        "Fisiologia": "physiology",
        "Biochimica": "biochemistry",
        "Biofisica": "biophysics",
        "Biostatistica": "biostatistics",
        "Altro": "other",
        
        // Espagnol
        "Anatomía": "anatomy",
        "Fisiología": "physiology",
        "Bioquímica": "biochemistry",
        "Biofísica": "biophysics",
        "Bioestadística": "biostatistics",
        "Otro": "other",
        
        // Russe
        "Анатомия": "anatomy",
        "Физиология": "physiology",
        "Биохимия": "biochemistry",
        "Биофизика": "biophysics",
        "Биостатистика": "biostatistics",
        "Другое": "other"
    ]
}
