import Foundation

// MARK: - Category Management System
struct CategoryManager {
    
    // Clés constantes pour les catégories par défaut (ne changent jamais)
    static let defaultCategoryKeys = [
        "anatomy",
        "physiology", 
        "biochemistry",
        "biophysics",
        "biostatistics"
    ]
    
    static let otherCategoryKey = "other"
    
    // Fonction pour obtenir le nom affiché d'une catégorie
    static func displayName(for categoryKey: String) -> String {
        switch categoryKey {
        case "anatomy": return L("category.anatomy")
        case "physiology": return L("category.physiology")
        case "biochemistry": return L("category.biochemistry")
        case "biophysics": return L("category.biophysics")
        case "biostatistics": return L("category.biostatistics")
        case "other": return L("category.other")
        default: return categoryKey // Catégorie personnalisée, retourne le nom tel quel
        }
    }
    
    // Fonction pour obtenir la clé à partir du nom affiché (pour migration)
    static func keyForDisplayName(_ displayName: String) -> String {
        // Vérifier d'abord les traductions françaises
        if displayName == "Anatomie" { return "anatomy" }
        if displayName == "Physiologie" { return "physiology" }
        if displayName == "Biochimie" { return "biochemistry" }
        if displayName == "Biophysique" { return "biophysics" }
        if displayName == "Biostatistiques" { return "biostatistics" }
        if displayName == "Autre" { return "other" }
        
        // Vérifier les traductions anglaises
        if displayName == "Anatomy" { return "anatomy" }
        if displayName == "Physiology" { return "physiology" }
        if displayName == "Biochemistry" { return "biochemistry" }
        if displayName == "Biophysics" { return "biophysics" }
        if displayName == "Biostatistics" { return "biostatistics" }
        if displayName == "Other" { return "other" }
        
        // Si aucune correspondance, c'est une catégorie personnalisée
        return displayName
    }
}

// MARK: - Modified RevisionManager with Category Keys
extension RevisionManager {
    
    // Catégories par défaut (utilise les clés constantes)
    var defaultCategories: [String] {
        return CategoryManager.defaultCategoryKeys
    }
    
    // Obtenir toutes les catégories avec leurs noms affichés
    func getAllCategoriesWithDisplayNames() -> [(key: String, displayName: String)] {
        let allKeys = defaultCategories + customCategories
        return allKeys.map { key in
            (key: key, displayName: CategoryManager.displayName(for: key))
        }
    }
    
    // Version modifiée pour l'affichage
    func getAllCategories() -> [String] {
        return getAllCategoriesWithDisplayNames().map { $0.displayName }
    }
    
    // Fonction de migration pour les données existantes
    func migrateExistingCategories() {
        var needsSave = false
        
        // Migrer les subjects
        for i in subjects.indices {
            let newKey = CategoryManager.keyForDisplayName(subjects[i].category)
            if newKey != subjects[i].category {
                subjects[i].category = newKey
                needsSave = true
            }
        }
        
        // Migrer les catégories personnalisées
        for i in customCategories.indices {
            let newKey = CategoryManager.keyForDisplayName(customCategories[i])
            if newKey != customCategories[i] && !CategoryManager.defaultCategoryKeys.contains(newKey) {
                customCategories[i] = newKey
                needsSave = true
            }
        }
        
        // Nettoyer les catégories personnalisées qui sont maintenant par défaut
        customCategories.removeAll { categoryKey in
            CategoryManager.defaultCategoryKeys.contains(CategoryManager.keyForDisplayName(categoryKey))
        }
        
        if needsSave {
            saveData()
        }
    }
    
    // Version corrigée de deleteCategory
    func deleteCategory(_ categoryKey: String) {
        if !defaultCategories.contains(categoryKey) {
            customCategories.removeAll { $0 == categoryKey }
            
            for i in subjects.indices {
                if subjects[i].category == categoryKey {
                    subjects[i].category = CategoryManager.otherCategoryKey
                }
            }
            
            saveData()
        }
    }
    
    // Version corrigée de addCategory
    func addCategory(_ categoryDisplayName: String) {
        let trimmed = categoryDisplayName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            // Utiliser le nom affiché comme clé pour les catégories personnalisées
            let categoryKey = trimmed
            
            // Vérifier si ce n'est pas déjà une catégorie par défaut
            let isDefaultCategory = CategoryManager.defaultCategoryKeys.contains { key in
                CategoryManager.displayName(for: key) == trimmed
            }
            
            if !isDefaultCategory && !customCategories.contains(categoryKey) {
                customCategories.append(categoryKey)
                saveData()
            }
        }
    }
}