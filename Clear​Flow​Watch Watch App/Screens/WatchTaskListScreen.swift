//
//  WatchTaskListScreen.swift
//  ClearFlowWatch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import SwiftUI
import SwiftData

struct WatchTaskListScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<TaskItem> { $0.project == nil },
        sort: \TaskItem.dueDate,
        order: .forward
    ) private var tasks: [TaskItem]
    
    @State private var viewModel = WatchTaskListViewModel()
    @State private var path = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
                List {
                    ProgressHeader(
                        completedCount: viewModel.completedTasksCount(from: tasks),
                        totalCount: tasks.count
                    )
                    .id("top")
                    .onAppear { viewModel.showScrollToBottom = true }
                    .onDisappear { viewModel.showScrollToBottom = false }
                    
                    ForEach(viewModel.groupedTasks(from: tasks), id: \.date) { section in
                        Section {
                            ForEach(section.tasks) { task in
                                Button {
                                    path.append(WatchRoute.taskDetails(task))
                                } label: {
                                    WatchTaskRow(task: task)
                                        .swipeActions(edge: .leading) {
                                            Button(task.completed ? "Mark Incomplete" : "Mark Complete",
                                                   systemImage: task.completed ? "xmark" : "checkmark") {
                                                viewModel.toggleCompleteTask(task: task, context: modelContext)
                                            }
                                            .tint(task.completed ? .orange : .green)
                                        }
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                            }
                            .onDelete { offsets in
                                let filtered = viewModel.filteredTasks(from: tasks)
                                for index in offsets {
                                    viewModel.deleteTask(task: filtered[index], context: modelContext)
                                }
                            }
                        } header: {
                            Text(viewModel.sectionTitle(for: section.date))
                                .font(.title3)
                        }
                        .id(section.date)
                    }
                    .toolbar {
                        if viewModel.showScrollToBottom {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Scroll to latest task", systemImage: "chevron.down") {
                                    withAnimation(.easeInOut) {
                                        proxy.scrollTo(viewModel.closestDateToNow(from: tasks), anchor: .top)
                                    }
                                }
                                .labelStyle(.iconOnly)
                            }
                        }
                    }
                }
                .task {
                    guard let closest = viewModel.closestDateToNow(from: tasks) else { return }
                    try? await Task.sleep(for: .seconds(2))
                    withAnimation(.easeInOut) {
                        proxy.scrollTo(closest, anchor: .top)
                    }
                }
            }
            .searchable(text: $viewModel.query)
            .navigationDestination(for: WatchRoute.self) { route in
                switch route {
                case .taskDetails(let task):
                    WatchTaskDetailScreen(viewModel: WatchTaskDetailViewModel(task: task))
                case .focusTimer(let task):
                    WatchFocusTimerScreen(task: task)
                case .project(let project):
                    WatchProjectDetailScreen(project: project) { path.append($0) }
                }
            }
        }
    }
}

// MARK: - Progress Header

private struct ProgressHeader: View {
    let completedCount: Int
    let totalCount: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Current Progress")
                .font(.title3.bold())
            
            if completedCount == totalCount {
                Text("All tasks completed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("**\(completedCount)** of \(totalCount) completed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    WatchTaskListScreen()
}
