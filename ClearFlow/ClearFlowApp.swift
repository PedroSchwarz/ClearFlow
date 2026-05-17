//
//  ClearFlowApp.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import SwiftData
import ActivityKit
import BackgroundTasks

@main
struct ClearFlowApp: App {
    @AppStorage("useFaceID") private var useFaceID: Bool = true
    
    @State private var viewModel: AppViewModel = AppViewModel(localAuthService: .init())
    
    private let notificationService = NotificationService.shared
    
    var sharedModelContainer: ModelContainer = {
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
                await viewModel.authenticate(checkFaceID: useFaceID)
                _ = await notificationService.requestAuthorization()
                
                // Auto-start Live Activity for the most urgent task
                let context = sharedModelContainer.mainContext
                let descriptor = FetchDescriptor<TaskItem>(
                    predicate: #Predicate<TaskItem> { $0.completed == false },
                    sortBy: [SortDescriptor(\.dueDate, order: .forward)]
                )
                if let tasks = try? context.fetch(descriptor) {
                    LiveActivityService.shared.startActivityForMostUrgentTask(from: tasks)
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
