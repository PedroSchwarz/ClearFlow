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
        let schema = Schema([TaskItem.self, Checklist.self])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            
            // Enable automatic merging of external changes
            container.mainContext.autosaveEnabled = true
            
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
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
                await viewModel.authenticate(checkFaceID: useFaceID)
                _ = await notificationService.requestAuthorization()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
