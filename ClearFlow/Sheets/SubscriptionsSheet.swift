//
//  SubscriptionsSheet.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 05/04/26.
//

import SwiftUI
import StoreKit

struct SubscriptionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    @State private var isPurchasing = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var purchaseTrigger = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                if let product = subscriptionService.product {
                    subscriptionContent(for: product)
                } else {
                    VStack(spacing: 12) {
                        ProgressView("Loading...")
                        
                        Text("Unable to load subscription. Please try again.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Button("Retry") {
                            Task {
                                await subscriptionService.loadProduct()
                            }
                        }
                    }
                }
            }
            .navigationTitle("Premium Subscription")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem {
                    Button(role: .close) { dismiss() }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "Something went wrong. Please try again later.")
            }
        }
        .task {
            if subscriptionService.product == nil {
                await subscriptionService.loadProduct()
            }
        }
    }
    
    @ViewBuilder
    private func subscriptionContent(for product: Product) -> some View {
        ScrollView {
            LazyVStack(spacing: 24) {
                Image(.clearFlow)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                
                // Header
                VStack(spacing: 12) {
                    Text("ClearFlow Premium")
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)
                    
                    Text("You have full access to all premium features for 1 year.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top)
                
                // Features
                ZStack(alignment: .topTrailing) {
                    Circle()
                        .fill(Color.places.opacity(0.2))
                        .frame(width: 175, height: 175)
                        .blur(radius: 10)
                        .offset(x: -75)
                        .phaseAnimator(reduceMotion ? [false] : [false, true]) { content, phase in
                            content
                                .scaleEffect(phase ? 1.15 : 0.95)
                                .offset(
                                    x: phase ? -55 : -75,
                                    y: phase ? -75 : -95
                                )
                        } animation: { phase in
                                .easeInOut(duration: 10)
                        }
                    
                    Circle()
                        .fill(Color.financial.opacity(0.5))
                        .frame(width: 150, height: 150)
                        .blur(radius: 10)
                        .offset(y: 100)
                        .phaseAnimator(reduceMotion ? [false] : [false, true]) { content, phase in
                            content
                                .scaleEffect(phase ? 1.15 : 0.95)
                                .offset(
                                    x: phase ? -55 : -75,
                                    y: phase ? -75 : -95
                                )
                        } animation: { phase in
                                .easeInOut(duration: 10)
                        }
                    
                    Circle()
                        .fill(Color.goods.opacity(0.5))
                        .frame(width: 200, height: 200)
                        .blur(radius: 10)
                        .offset(x: -50, y: 220)
                        .phaseAnimator(reduceMotion ? [false] : [false, true]) { content, phase in
                            content
                                .scaleEffect(phase ? 1.15 : 0.95)
                                .offset(
                                    x: phase ? -55 : -75,
                                    y: phase ? -75 : -95
                                )
                        } animation: { phase in
                                .easeInOut(duration: 10)
                        }
                    
                    Circle()
                        .fill(Color.career.opacity(0.5))
                        .frame(width: 150, height: 150)
                        .blur(radius: 10)
                        .offset(x: 30, y: 250)
                        .phaseAnimator(reduceMotion ? [false] : [false, true]) { content, phase in
                            content
                                .scaleEffect(phase ? 1.15 : 0.95)
                                .offset(
                                    x: phase ? -55 : -75,
                                    y: phase ? -75 : -95
                                )
                        } animation: { phase in
                                .easeInOut(duration: 10)
                        }
                    
                    VStack(alignment: .leading, spacing: 16) {
                        FeatureRow(
                            icon: "infinity",
                            text: String(localized: ".unlimitedTasks", defaultValue: "Unlimited tasks & checklists — no caps, no limits"),
                            color: .purple
                        )
                        FeatureRow(
                            icon: "photo.badge.plus.fill",
                            text: String(localized: ".unlockImages", defaultValue: "Add images to any task for richer, more visual plans"),
                            color: .orange
                        )
                        FeatureRow(
                            icon: "calendar",
                            text: String(localized: ".unlockCalendar", defaultValue: "See all your deadlines in a clean, distraction-free calendar"),
                            color: .red
                        )
                        FeatureRow(
                            icon: "document.on.document.fill",
                            text: String(localized: ".unlockDuplication", defaultValue: "Duplicate any task instantly and save setup time"),
                            color: .mint
                        )
                        FeatureRow(
                            icon: "brain.fill",
                            text: String(localized: ".getAiPoweredSuggestions", defaultValue: "AI suggestions tailored to your goals and habits"),
                            color: .pink
                        )
                        FeatureRow(
                            icon: "magnifyingglass",
                            text: String(localized: ".quickSearch", defaultValue: "Find any task in seconds with instant search"),
                            color: .blue
                        )
                    }
                    .padding(16)
                    .glassEffect(.regular, in: .rect(cornerRadius: 8))
                    .clipShape(.rect(cornerRadius: 8))
                }
                
                VStack(spacing: 4) {
                    Text("By subscribing, you agree to our")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 4) {
                        Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                        
                        Text("and")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Link("Privacy Policy", destination: URL(string: "https://sites.google.com/view/lifeflow-goals-privacy-policy/home")!)
                    }
                    .font(.subheadline)
                }
                
                Spacer()
                
                // Pricing
                VStack(spacing: .zero) {
                    Text(product.displayPrice)
                        .font(.system(size: 48, weight: .bold))
                    
                    Text("1-year subscription")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    
                    if let monthlyPrice = calculateMonthlyPrice(from: product.price, with: product.priceFormatStyle.locale) {
                        Text("Only \(monthlyPrice)/month")
                            .font(.caption)
                            .contrastAwareForeground(.green)
                            .padding(.top, 16)
                    }
                }
                .accessibilityElement(children: .combine)
                
                // Purchase Button
                Button {
                    purchaseTrigger.toggle()
                    Task {
                        await purchase(product)
                    }
                } label: {
                    if isPurchasing {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Subscribe now")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.glassProminent)
                .disabled(isPurchasing)
                .sensoryFeedback(.impact(weight: .medium), trigger: purchaseTrigger)
                
                // Terms
                VStack(spacing: 4) {
                    Text("Auto-renews annually")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    
                    Button("Restore Purchases") {
                        Task {
                            await restorePurchases()
                        }
                    }
                    .font(.caption)
                }
            }
            .padding(.horizontal)
        }
        .scrollIndicators(.hidden)
    }
    
    // MARK: - Methods
    
    private func purchase(_ product: Product) async {
        isPurchasing = true
        defer { isPurchasing = false }
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await subscriptionService.checkSubscriptionStatus()
                    dismiss()
                    
                case .unverified:
                    errorMessage = "The purchase could not be verified"
                    showError = true
                }
                
            case .userCancelled:
                // User cancelled, do nothing
                break
                
            case .pending:
                errorMessage = "Purchase pending. Please wait for approval"
                showError = true
                
            @unknown default:
                break
            }
        } catch {
            errorMessage = "Purchase error: \(error.localizedDescription)"
            showError = true
        }
    }
    
    private func restorePurchases() async {
        do {
            try await subscriptionService.restorePurchases()
            
            // Check if subscription is active after restore
            if subscriptionService.isPremium {
                dismiss()
            } else {
                errorMessage = "No purchases found to restore"
                showError = true
            }
        } catch {
            errorMessage = "Restore error: \(error.localizedDescription)"
            showError = true
        }
    }
    
    private func calculateMonthlyPrice(from annualPrice: Decimal, with locale: Locale) -> String? {
        let monthlyPrice = annualPrice / 12
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = locale
        return formatter.string(from: monthlyPrice as NSNumber)
    }
}

// MARK: - Feature Row

struct FeatureRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    let icon: String
    let text: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .resizable()
                .scaledToFit()
                .frame(width: 18)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            
            Text(text)
                .font(.callout)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
            
            Spacer()
        }
    }
}

// MARK: - Preview

#Preview {
    SubscriptionSheet()
}
