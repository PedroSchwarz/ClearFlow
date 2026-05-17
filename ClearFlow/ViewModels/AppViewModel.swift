//
//  AppViewModel.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import Foundation

@MainActor
@Observable
final class AppViewModel {
    private(set) var isLoading: Bool = false
    private(set) var isAuthenticated: Bool = false
    
    let localAuthService: LocalAuthService
    
    init(localAuthService: LocalAuthService) {
        self.localAuthService = localAuthService
    }
    
    func authenticate(checkFaceID: Bool) async {
        isLoading = true
        
        try? await Task.sleep(for: .seconds(1))
        
        if checkFaceID == false {
            isAuthenticated = true
            isLoading = false
            return
        }
        
        do {
            isAuthenticated = try await localAuthService.authenticate()
        } catch {
            isAuthenticated = false
        }
        
        isLoading = false
    }
}
