//
//  SplitHomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI
import StoreKit
import SwiftData

struct SplitHomeScreen: View {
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
    @State private var selectedRoute: Route? = nil
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    
    private var hasReachedTasksLimitsForToday: Bool {
        viewModel.hasReachedTasksLimit(from: tasks, isPremium: subscriptionService.isPremium)
    }
    
    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            ScreenBackground {
                TaskListContent(
                    tasks: tasks,
                    viewModel: viewModel,
                    subscriptionService: subscriptionService,
                    onRouteSelected: { selectedRoute = $0 }
                )
            }
            .navigationTitle(viewModel.title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {
                        selectedRoute = .settings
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
                        selectedRoute = .saveTask(task: nil)
                    }
                    .disabled(hasReachedTasksLimitsForToday)
                }
            }
            .if(subscriptionService.isPremium) {
                $0
                    .searchable(text: $viewModel.search, prompt: "Search task by key...")
                    .searchToolbarBehavior(.minimize)
            }
            .navigationSplitViewColumnWidth(min: 420, ideal: 420, max: 420)
        } detail: {
            Group {
                if let route = selectedRoute {
                    detailContent(for: route)
                } else {
                    ContentUnavailableView("Select a Task", systemImage: "checklist", description: Text("Choose a task from the sidebar to view its details."))
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .sheet(isPresented: $viewModel.showAISuggestions) {
            AISuggestionSheet(selectedDate: viewModel.selectedDate)
        }
        .sheet(isPresented: $showTutorial) {
            TutorialScreen(showActions: true)
                .interactiveDismissDisabled(true)
        }
        .onChange(of: tasks) {
            guard let route = selectedRoute else { return }
            switch route {
            case .task(let task), .saveTask(.some(let task)):
                if !tasks.contains(where: { $0.id == task.id }) {
                    selectedRoute = nil
                }
            default:
                break
            }
        }
        .onAppear { updateAppCycleAndRequestReview() }
    }
    
    // MARK: Detail content
    
    @ViewBuilder
    private func detailContent(for route: Route) -> some View {
        switch route {
        case .task(let task):
            NavigationStack {
                TaskScreen(
                    task: task,
                    onEdit: { selectedRoute = .saveTask(task: task) },
                    onNavigateToTask: { selectedRoute = .task(task: $0) }
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") {
                            selectedRoute = nil
                        }
                    }
                }
            }
        case .saveTask(let task):
            NavigationStack {
                SaveTaskScreen(task: task)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") {
                                selectedRoute = nil
                            }
                        }
                    }
            }
        case .settings:
            NavigationStack {
                SettingsScreen()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") {
                                selectedRoute = nil
                            }
                        }
                    }
            }
        case .project, .saveProject, .saveTaskInProject, .mindMap:
            EmptyView()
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
    SplitHomeScreen()
}
