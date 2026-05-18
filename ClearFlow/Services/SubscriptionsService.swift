//
//  SubscriptionsService.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import Foundation
import StoreKit

/// A service responsible for querying the user's subscription status using StoreKit 2.
@MainActor
@Observable
public final class SubscriptionsService {
    public static let shared = SubscriptionsService()
    
    private var updateListenerTask: Task<Void, Error>?
    
    /// The current premium subscription status
    public private(set) var isPremium: Bool = true
    
    /// Loading state for subscription status
    public private(set) var isLoading: Bool = false
    
    /// The available product for purchase
    public private(set) var product: Product?
    
    /// The product identifier for the premium annual subscription.
    let premiumAnnualProductID = "br.com.pedroschwarz.ClearFlow.subscription.premium.annual"
    
    private init() {
        // Start listening for transaction updates
//        updateListenerTask = listenForTransactions()
        
        // Load initial status and product
//        Task {
//            await checkSubscriptionStatus()
//            await loadProduct()
//        }
    }
    
    // MARK: - Public Methods
    
    /// Loads the product information from the App Store
    public func loadProduct() async {
        return
//        do {
//            let products = try await Product.products(for: [premiumAnnualProductID])
//            product = products.first
//        } catch {
//            print("Error loading product: \(error)")
//        }
    }
    
    /// Restores previous purchases
    public func restorePurchases() async throws {
        try await AppStore.sync()
        await checkSubscriptionStatus()
    }
    
    /// Checks and updates the current subscription status
    public func checkSubscriptionStatus() async {
        isLoading = true
        defer { isLoading = false }
        
        isPremium = await isPremiumAnnualActive()
    }
    
    // MARK: - Private Methods
    
    /// Returns true if the user currently has an active premium annual subscription entitlement.
    ///
    /// This checks the user's current entitlements on-device using StoreKit 2.
    /// - Returns: `true` if the entitlement is verified and active; otherwise `false`.
    private func isPremiumAnnualActive() async -> Bool {
        // Iterate over the user's current entitlements.
        for await result in Transaction.currentEntitlements {
            // Verify the transaction (ensures it's signed by Apple and not tampered).
            guard case .verified(let transaction) = result else { continue }
            
            // Match on the product identifier we're interested in.
            guard transaction.productID == premiumAnnualProductID else { continue }
            
            // Ensure the transaction is not revoked and not expired.
            let isRevoked = (transaction.revocationDate != nil)
            let isExpired = (transaction.expirationDate?.timeIntervalSinceNow ?? .infinity) <= 0
            
            if !isRevoked && !isExpired {
                return true
            }
        }
        
        return false
    }
    
    // MARK: - Transaction Listener
    
    /// Listens for transaction updates from the App Store.
    ///
    /// This ensures we don't miss any successful purchases, renewals, or other transaction events.
    private func listenForTransactions() -> Task<Void, Error> {
        Task {
            // Iterate through any transactions that didn't come from a direct call to `purchase()`.
            for await result in Transaction.updates {
                do {
                    let transaction = try checkVerified(result)
                    
                    // Update subscription status
                    await checkSubscriptionStatus()
                    await loadProduct()
                    
                    // Always finish a transaction.
                    await transaction.finish()
                } catch {
                    // StoreKit has a transaction that fails verification. Don't deliver content to the user.
                    print("Transaction failed verification: \(error)")
                }
            }
        }
    }
    
    /// Verifies that the transaction is signed by Apple and not tampered with.
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }
}

// MARK: - Store Error

enum StoreError: Error {
    case failedVerification
}
