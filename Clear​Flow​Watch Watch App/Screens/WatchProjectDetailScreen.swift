//
//  WatchProjectDetailScreen.swift
//  ClearFlowWatch Watch App
//

import SwiftUI
import SwiftData

struct WatchProjectDetailScreen: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var project: Project

    @State private var viewModel = WatchProjectDetailViewModel()

    let onRouteSelected: (WatchRoute) -> Void

    private var tasks: [TaskItem] {
        project.sortedTasks
    }

    var body: some View {
        ScrollViewReader { proxy in
            List {
                ProjectHeader(project: project)
                    .listRowBackground(Color.clear)

                if tasks.isEmpty {
                    ContentUnavailableView {
                        Label("No tasks yet", systemImage: "checklist")
                    } description: {
                        Text("Add tasks on your iPhone to see them here.")
                            .multilineTextAlignment(.center)
                    }
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(tasks) { task in
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                onRouteSelected(.taskDetails(task))
                            } label: {
                                WatchTaskRow(task: task, hideDueDate: true)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)

                            if let dependency = task.firstIncompleteDependency {
                                Button {
                                    withAnimation(.smooth) {
                                        proxy.scrollTo(dependency.id, anchor: .top)
                                    }
                                } label: {
                                    Label("Depends on: \(dependency.title)", systemImage: "lock.fill")
                                        .font(.caption)
                                        .lineLimit(1)
                                        .foregroundStyle(.orange)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .id(task.id)
                        .swipeActions(edge: .leading) {
                            Button(task.completed ? "Mark Incomplete" : "Mark Complete",
                                   systemImage: task.completed ? "xmark" : "checkmark") {
                                viewModel.toggleCompleteTask(task: task, context: modelContext)
                            }
                            .tint(task.completed ? .orange : .green)
                        }
                    }
                }
            }
            .navigationTitle(project.name)
        }
    }
}

// MARK: - Project Header

private struct ProjectHeader: View {
    let project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: project.icon)
                    .foregroundStyle(project.color)

                Text(project.name)
                    .font(.title3.bold())
                    .lineLimit(1)
            }

            if project.totalTasksCount == 0 {
                Text("No tasks yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if project.completedTasksCount == project.totalTasksCount {
                Text("All tasks completed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("**\(project.completedTasksCount)** of \(project.totalTasksCount) completed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if project.totalTasksCount > 0 {
                ProgressView(value: project.progress)
                    .tint(project.color)
            }
        }
        .padding(.vertical, 2)
    }
}
