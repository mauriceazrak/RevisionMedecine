import SwiftUI

struct RemoveAdsView: View {
    @ObservedObject var purchaseManager = PurchaseManager.shared
    @Environment(\.presentationMode) var presentationMode
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: ModernDesign.Spacing.xl) {
                    // Header
                    VStack(spacing: ModernDesign.Spacing.md) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [ModernDesign.Colors.primary.opacity(0.2),
                                            ModernDesign.Colors.primary.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                                .frame(width: 100, height: 100)
                            
                            Image(systemName: "sparkles")
                                .font(.system(size: 50, weight: .bold))
                                .foregroundColor(ModernDesign.Colors.primary)
                        }
                        
                        Text(L("removeads.title"))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        
                        Text(L("removeads.subtitle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, ModernDesign.Spacing.lg)
                    }
                    .padding(.top, ModernDesign.Spacing.xl)
                    
                    // Avantages
                    VStack(spacing: ModernDesign.Spacing.md) {
                        BenefitRow(
                            icon: "nosign",
                            title: L("removeads.benefit.no_ads"),
                            subtitle: L("removeads.benefit.no_ads.subtitle")
                        )
                        
                        BenefitRow(
                            icon: "bolt.fill",
                            title: L("removeads.benefit.faster"),
                            subtitle: L("removeads.benefit.faster.subtitle")
                        )
                        
                        BenefitRow(
                            icon: "checkmark.seal.fill",
                            title: L("removeads.benefit.lifetime"),
                            subtitle: L("removeads.benefit.lifetime.subtitle")
                        )
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // Etat Achat
                    if purchaseManager.hasRemovedAds {
                        ModernCard {
                            HStack(spacing: ModernDesign.Spacing.md) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(ModernDesign.Colors.success)
                                
                                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                                    Text(L("removeads.already_purchased"))
                                        .font(.system(size: 16, weight: .bold))
                                    
                                    Text(L("removeads.thank_you"))
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                            }
                        }
                        .padding(.horizontal, ModernDesign.Spacing.lg)
                    }
                    
                    // Pulsanti
                    VStack(spacing: ModernDesign.Spacing.md) {
                        if !purchaseManager.hasRemovedAds {
                            Button(action: {
                                Task {
                                    await purchaseAds()
                                }
                            }) {
                                HStack {
                                    if purchaseManager.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Image(systemName: "cart.fill")
                                        // Le prix n'apparaît qu'une fois renvoyé par l'App Store.
                                        Text(
                                            purchaseManager.productPrice.isEmpty
                                                ? L("removeads.purchase")
                                                : L("removeads.purchase") + " - \(purchaseManager.productPrice)"
                                        )
                                    }
                                }
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(
                                        colors: [ModernDesign.Colors.primary,
                                                ModernDesign.Colors.accent],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.md)
                                )
                                .shadow(color: ModernDesign.Colors.primary.opacity(0.3),
                                       radius: 8, x: 0, y: 4)
                            }
                            .disabled(purchaseManager.isLoading || purchaseManager.removeAdsProduct == nil)
                            .opacity(purchaseManager.removeAdsProduct == nil ? 0.5 : 1.0)
                        }
                        
                        Button(action: {
                            Task {
                                await restorePurchases()
                            }
                        }) {
                            HStack {
                                if purchaseManager.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .primary))
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                    Text(L("removeads.restore"))
                                }
                            }
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(ModernDesign.Colors.primary)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.quaternary, in: RoundedRectangle(cornerRadius: ModernDesign.CornerRadius.md))
                        }
                        .disabled(purchaseManager.isLoading)
                    }
                    .padding(.horizontal, ModernDesign.Spacing.lg)
                    
                    // Info legali
                    Text(L("removeads.legal"))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, ModernDesign.Spacing.xl)
                }
                .padding(.bottom, ModernDesign.Spacing.xl)
            }
            .navigationTitle(L("settings.remove_ads"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("alert.close")) {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .alert(L("removeads.error.title"), isPresented: $showError) {
            Button(L("alert.ok"), role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    private func purchaseAds() async {
        do {
            try await purchaseManager.purchaseRemoveAds()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    private func restorePurchases() async {
        do {
            try await purchaseManager.restorePurchases()
            if purchaseManager.hasRemovedAds {
                errorMessage = L("removeads.restore.success")
            } else {
                errorMessage = L("removeads.restore.not_found")
            }
            showError = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}

struct BenefitRow: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        ModernCard {
            HStack(spacing: ModernDesign.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(ModernDesign.Colors.primary.opacity(0.2))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(ModernDesign.Colors.primary)
                }
                
                VStack(alignment: .leading, spacing: ModernDesign.Spacing.xs) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                    
                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
        }
    }
}

struct RemoveAdsView_Previews: PreviewProvider {
    static var previews: some View {
        RemoveAdsView()
    }
}
