import Foundation
import StoreKit


class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()
    
    @Published var hasRemovedAds = false
    @Published var isLoading = false
    @Published var removeAdsProduct: Product?

    /// Prix affiché, tel que l'App Store le renvoie (devise et format du pays
    /// de l'utilisateur). Vide tant que le produit n'est pas chargé : on ne
    /// fabrique jamais de prix, sous peine d'en afficher un faux si le
    /// chargement échoue ou si le tarif change dans App Store Connect.
    @Published var productPrice: String = ""
    
    // Ton vrai Product ID depuis App Store Connect
    private let removeAdsProductID = "com.mauriceazrak.revisionmedecine.removeads"
    
    private init() {
        loadPurchaseStatus()
        Task {
            await updatePurchasedProducts()
            await loadProduct()
        }
    }
    
    // Charge le produit depuis l'App Store
    @MainActor
    func loadProduct() async {
        do {
            print("🔍 Tentative de chargement du produit: \(removeAdsProductID)")
            let products = try await Product.products(for: [removeAdsProductID])
            print("📦 Produits trouvés: \(products.count)")
            
            if let product = products.first {
                removeAdsProduct = product
                productPrice = product.displayPrice
                print("✅ Produit chargé: \(product.displayName) - \(product.displayPrice)")
            } else {
                print("❌ Aucun produit trouvé avec l'ID: \(removeAdsProductID)")
                removeAdsProduct = nil
                productPrice = ""
            }
        } catch {
            print("❌ Erreur chargement produit: \(error.localizedDescription)")
            removeAdsProduct = nil
            productPrice = ""
        }
    }
    
    // Charge l'état sauvegardé localement
    func loadPurchaseStatus() {
        hasRemovedAds = UserDefaults.standard.bool(forKey: "hasRemovedAds")
    }
    
    // Sauvegarde l'état localement
    func savePurchaseStatus() {
        UserDefaults.standard.set(hasRemovedAds, forKey: "hasRemovedAds")
    }
    
    // Vérifie les achats avec StoreKit 2
    @MainActor
    func updatePurchasedProducts() async {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else {
                continue
            }
            
            if transaction.productID == removeAdsProductID {
                hasRemovedAds = true
                savePurchaseStatus()
            }
        }
    }
    
    // Achète la suppression des publicités
    @MainActor
    func purchaseRemoveAds() async throws {
        isLoading = true
        defer { isLoading = false }
        
        // Utilise le produit déjà chargé ou charge-le
        let product: Product
        if let existingProduct = removeAdsProduct {
            product = existingProduct
        } else {
            guard let loadedProduct = try await Product.products(for: [removeAdsProductID]).first else {
                throw PurchaseError.productNotFound
            }
            product = loadedProduct
            removeAdsProduct = product
            productPrice = product.displayPrice
        }
        
        let result = try await product.purchase()
        
        switch result {
        case .success(let verification):
            switch verification {
            case .verified(let transaction):
                hasRemovedAds = true
                savePurchaseStatus()
                await transaction.finish()
            case .unverified:
                throw PurchaseError.verificationFailed
            }
        case .userCancelled:
            throw PurchaseError.cancelled
        case .pending:
            throw PurchaseError.pending
        @unknown default:
            throw PurchaseError.unknown
        }
    }
    
    // Restaure les achats
    @MainActor
    func restorePurchases() async throws {
        isLoading = true
        defer { isLoading = false }
        
        try await AppStore.sync()
        await updatePurchasedProducts()
    }
    
    // Pour les utilisateurs ayant déjà payé avant l'intégration AdMob
    func grantAdFreeForEarlyAdopters() {
        // Appelle cette fonction pour les utilisateurs ayant acheté avant
        hasRemovedAds = true
        savePurchaseStatus()
    }
}

enum PurchaseError: LocalizedError {
    case productNotFound
    case verificationFailed
    case cancelled
    case pending
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .productNotFound:
            return "Prodotto non trovato"
        case .verificationFailed:
            return "Verifica acquisto fallita"
        case .cancelled:
            return "Acquisto annullato"
        case .pending:
            return "Acquisto in attesa"
        case .unknown:
            return "Errore sconosciuto"
        }
    }
}
