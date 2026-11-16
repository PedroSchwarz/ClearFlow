//
//  ClearFlowApp.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import SwiftData
import BackgroundTasks

@main
struct ClearFlowApp: App {
    @AppStorage("useFaceID") private var useFaceID: Bool = true
    
    @State private var viewModel: AppViewModel = AppViewModel(localAuthService: .init())
    
    private let notificationService = NotificationService.shared
    
    var sharedModelContainer: ModelContainer = {
        #if DEBUG
        if DemoData.isEnabled { return DemoData.makeContainer() }
        #endif
        let container = ModelContainerProvider.makeContainer()
        container.mainContext.autosaveEnabled = true
        return container
    }()

    private static let backgroundTaskIdentifier = "com.clearflow.taskReminder"
    
    init() {
        UserDefaults.standard.register(defaults: [
            "useFaceID": true
        ])
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if viewModel.isLoading {
                    SplashScreen()
                } else if viewModel.isAuthenticated {
                    AdaptiveHomeScreen()
                } else {
                    UnlockAppScreen {
                        Task {
                            await viewModel.authenticate(checkFaceID: useFaceID)
                        }
                    }
                }
            }
            .task {
                #if DEBUG
                if DemoData.isEnabled {
                    await viewModel.authenticate(checkFaceID: false)
                    return
                }
                #endif
                await viewModel.authenticate(checkFaceID: useFaceID)
                _ = await notificationService.requestAuthorization()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
