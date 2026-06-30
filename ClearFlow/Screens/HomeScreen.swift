//
//  HomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import StoreKit
import SwiftData

struct HomeScreen: View {
    @Environment(\.requestReview) var requestReview
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    @Query(
        filter: #Predicate<TaskItem> { $0.project == nil },
        sort: \TaskItem.dueDate,
        order: .forward
    ) private var tasks: [TaskItem]
    
    @AppStorage("appCycle") private var appCycle: Int = 0
    @AppStorage("showTutorial") private var showTutorial: Bool = true
    
    @State private var viewModel = HomeViewModel()
    @State private var path = NavigationPath()
    
    private var hasReachedTasksLimitsForToday: Bool {
        viewModel.hasReachedTasksLimit(from: tasks, isPremium: subscriptionService.isPremium)
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ScreenBackground {
                TaskListContent(
                    tasks: tasks,
                    viewModel: viewModel,
                    subscriptionService: subscriptionService,
                    onRouteSelected: { path.append($0) }
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {
                        path.append(Route.settings)
                    }
                }
                
                ToolbarItem {
                    Button("AI Suggestions", systemImage: "sparkles") {
                        viewModel.showAISuggestions = true
                    }
                    .disabled(subscriptionService.isPremium == false)
                }
                
                ToolbarItem {
                    Button("Add Task", systemImage: "plus") {
                        path.append(Route.saveTask(task: nil))
                    }
                    .disabled(hasReachedTasksLimitsForToday)
                }
            }
            .sheet(isPresented: $viewModel.showAISuggestions) {
                AISuggestionSheet(selectedDate: viewModel.selectedDate)
            }
            .if(subscriptionService.isPremium) {
                $0
                    .searchable(text: $viewModel.search, prompt: "Search task by key...")
                    .searchToolbarBehavior(.minimize)
            }
            .fullScreenCover(isPresented: $showTutorial) {
                TutorialScreen(showActions: true)
                    .interactiveDismissDisabled(true)
            }
            .onAppear { updateAppCycleAndRequestReview() }
            .navigationTitle(viewModel.title)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .saveTask(let task):
                    SaveTaskScreen(task: task)
                case .task(let task):
                    TaskScreen(
                        task: task,
                        onEdit: { path.append(Route.saveTask(task: task)) },
                        onNavigateToTask: { path.append(Route.task(task: $0)) }
                    )
                case .settings:
                    SettingsScreen()
                case .project, .saveProject, .saveTaskInProject, .mindMap:
                    EmptyView()
                }
            }
        }
    }
    
    // MARK: Request Review
    
    private func updateAppCycleAndRequestReview() {
        if appCycle > 10 { return }
        
        if appCycle == 10 {
            requestReview()
        }
        
        appCycle += 1
    }
}

#Preview {
    HomeScreen()
}
