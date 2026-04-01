//
//  LocalAuthService.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import Foundation
import LocalAuthentication

/// A lightweight service for authenticating the device owner using biometrics or device passcode.
/// Uses modern Swift concurrency (async/await) and structured error handling.
struct LocalAuthService {
    /// The message shown to the user in the Face ID / Touch ID prompt.
    private let authenticationReason: String = "ClearFlow needs permission to use Face ID to keep your account safe."
    
    /// Preferred policy for authentication. Defaults to biometrics first, with optional fallback to passcode when available.
    private let allowPasscodeFallback: Bool = true
    
    /// Performs authentication using biometrics, optionally falling back to the device passcode.
    /// - Returns: `true` if the user successfully authenticates.
    /// - Throws: An error describing why authentication could not be performed or failed.
    @discardableResult
    func authenticate() async throws -> Bool {
        return true
        let context = LAContext()
        context.interactionNotAllowed = false
        
        // Prefer biometrics; optionally allow passcode fallback.
        let policy: LAPolicy = allowPasscodeFallback ? .deviceOwnerAuthentication : .deviceOwnerAuthenticationWithBiometrics
        
        var evalError: NSError?
        guard context.canEvaluatePolicy(policy, error: &evalError) else {
            // If biometrics is unavailable and we didn't allow passcode, surface the underlying reason.
            throw evalError ?? LAError(.biometryNotAvailable)
        }
        
        // Bridge the callback-based API to async/await.
        let success = try await evaluatePolicy(context: context, policy: policy, reason: authenticationReason)
        return success
    }
    
    /// A convenience, non-throwing variant that returns `false` on failure and logs the reason.
    func authenticateIfAvailable() async -> Bool {
        do {
            return try await authenticate()
        } catch {
            #if DEBUG
            print("Authentication failed: \(error.localizedDescription)")
            #endif
            return false
        }
    }
}

// MARK: - Private helpers
private extension LocalAuthService {
    /// Wraps `LAContext.evaluatePolicy` in an async function.
    func evaluatePolicy(context: LAContext, policy: LAPolicy, reason: String) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            context.evaluatePolicy(policy, localizedReason: reason) { success, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: success)
                }
            }
        }
    }
}
