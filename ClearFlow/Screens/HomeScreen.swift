//
//  HomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import StoreKit
import SwiftData

enum Route: Hashable {
    case saveTask(task: TaskItem?)
    case task(task: TaskItem)
    case settings
}

struct HomeScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) var requestReview
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    @Query(sort: \TaskItem.dueDate, order: .forward) private var tasks: [TaskItem]
    
    @AppStorage("appCycle") private var appCycle: Int = 0
    @AppStorage("showTutorial") private var showTutorial: Bool = true
    
    @State private var viewModel = HomeViewModel()
    @State private var path = NavigationPath()
    
    private var selectedDateTasks: [TaskItem] {
        viewModel.selectedDateTasks(from: tasks)
    }
    
    private var filteredTasks: [TaskItem] {
        viewModel.filteredTasks(from: tasks)
    }
    
    private var hasReachedTasksLimitsForToday: Bool {
        viewModel.hasReachedTasksLimit(from: tasks, isPremium: subscriptionService.isPremium)
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ScreenBackground {
                ScrollViewReader { scroll in
                    ZStack(alignment: .bottomTrailing) {
                        List {
                            if subscriptionService.isPremium {
                                CalendarPageView(selectedDate: viewModel.selectedDate, tasksPerDay: viewModel.tasksPerDay(from: tasks)) { viewModel.selectDate($0) }
                                    .sensoryFeedback(.impact, trigger: viewModel.selectedDate)
                                    .frame(height: 100)
                                    .listRowSeparator(.hidden)
                                    .listRowBackground(Color.clear)
                                    .listRowInsets([.leading, .trailing, .bottom], .zero)
                                    .id("calendar-page")
                                    .onAppear { viewModel.showScrollToTop = false }
                                    .onDisappear { viewModel.showScrollToTop = true }
                            }
                            
                            if selectedDateTasks.isEmpty == false {
                                if hasReachedTasksLimitsForToday {
                                    NavigationLink(value: Route.settings, label: {
                                        Text("Unlock unlimited tasks—past, present, and future—and more with a Premium subscription.")
                                            .foregroundStyle(.secondary)
                                    })
                                    .listRowSeparator(.hidden)
                                    .listRowBackground(Color.clear)
                                }
                                
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(alignment: .bottom) {
                                        Text("Current Progress")
                                            .font(.title3.bold())
                                        
                                        Spacer()
                                        
                                        if subscriptionService.isPremium == false {
                                            Text("**\(selectedDateTasks.count)/10**")
                                                .font(.callout)
                                                .foregroundStyle(.secondary)
                                                .monospaced()
                                        }
                                    }
                                    
                                    if viewModel.completedTasksCount(from: tasks) == viewModel.totalTasksCount(from: tasks) {
                                        Text("All tasks completed")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("**\(viewModel.completedTasksCount(from: tasks))** of \(viewModel.totalTasksCount(from: tasks)) completed")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .transition(.opacity)
                                .animation(.bouncy, value: viewModel.selectedDate)
                                
                                ForEach(filteredTasks) { task in
                                    Button {
                                        path.append(Route.task(task: task))
                                    } label: {
                                        VStack(alignment: .leading) {
                                            HStack(alignment: .top) {
                                                Text(task.title)
                                                    .font(.headline)
                                                    .strikethrough(task.completed)
                                                
                                                Spacer(minLength: 32)
                                                
                                                Image(systemName: "circle.fill")
                                                    .foregroundStyle(task.color)
                                                    .shadow(radius: 2)
                                            }
                                            
                                            if task.notes.isEmpty == false {
                                                Text(task.notes)
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(2)
                                            }
                                            
                                            HStack(spacing: 6) {
                                                if task.completed {
                                                    Text("Completed")
                                                        .font(.system(size: 16))
                                                        .foregroundStyle(.green)
                                                } else {
                                                    Text("Due time:")
                                                        .font(.system(size: 16))
                                                    
                                                    Text(task.dueDate, format: .dateTime.hour().minute())
                                                        .font(.system(size: 16).bold())
                                                        .foregroundStyle(task.isOverdue ? .red : .primary)
                                                }
                                                
                                                Spacer(minLength: 32)
                                                
                                                if task.hasChecklistItems {
                                                    ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                                                        .tint(.green)
                                                        .frame(width: 64)
                                                }
                                            }
                                            .padding(.top, 4)
                                        }
                                        .swipeActions(edge: .leading) {
                                            Button(task.completed ? "Mark Incomplete" : "Mark Complete",
                                                   systemImage: task.completed ? "xmark" : "checkmark") {
                                                viewModel.toggleCompleteTask(task: task, context: modelContext)
                                            }
                                            .tint(task.completed ? .orange : .green)
                                            
                                            Button("Edit", systemImage: "pencil") {
                                                path.append(Route.saveTask(task: task))
                                            }
                                            .tint(.blue)
                                        }
                                        .contentShape(.rect)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .onDelete(perform: deleteTask(for:))
                                .listRowBackground(Color.clear)
                                .transition(.opacity)
                                .animation(.bouncy, value: viewModel.selectedDate)
                            }
                        }
                        .listStyle(.plain)
                        .scrollIndicators(.hidden)
                        .transition(.opacity)
                        .animation(.bouncy, value: viewModel.selectedDate)
                        .overlay {
                            if selectedDateTasks.isEmpty {
                                ContentUnavailableView {
                                    Label("All clear for \(viewModel.allClearTitle)", systemImage: "checkmark.circle")
                                } description: {
                                    Text("You have no tasks scheduled.\nTake a moment to relax or plan ahead.")
                                        .multilineTextAlignment(.center)
                                }
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .transition(.opacity)
                                .animation(.bouncy, value: viewModel.selectedDate)
                            }
                        }
                        
                        if subscriptionService.isPremium {
                            Button {
                                withAnimation {
                                    scroll.scrollTo("calendar-page", anchor: .top)
                                }
                            } label: {
                                Image(systemName: "chevron.up")
                            }
                            .controlSize(.large)
                            .buttonBorderShape(.circle)
                            .buttonStyle(.glass)
                            .scaleEffect(viewModel.showScrollToTop ? 1 : 0)
                            .animation(.smooth, value: viewModel.showScrollToTop)
                        }
                    }
                }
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
                    TaskScreen(task: task) {
                        path.append(Route.saveTask(task: task))
                    }
                case .settings:
                    SettingsScreen()
                }
            }
        }
    }
    
    // MARK: Delete task
    
    private func deleteTask(for offsets: IndexSet) {
        for index in offsets {
            let task = filteredTasks[index]
            viewModel.deleteTask(task: task, context: modelContext)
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
