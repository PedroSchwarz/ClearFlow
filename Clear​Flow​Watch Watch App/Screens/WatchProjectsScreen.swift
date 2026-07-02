//
//  WatchProjectsScreen.swift
//  ClearFlowWatch Watch App
//

import SwiftUI
import SwiftData

struct WatchProjectsScreen: View {
    @Query(sort: \Project.createdAt, order: .reverse) private var projects: [Project]

    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if projects.isEmpty {
                    ContentUnavailableView {
                        Label("No projects yet", systemImage: "folder")
                    } description: {
                        Text("Create a project on your iPhone to see it here.")
                            .multilineTextAlignment(.center)
                    }
                } else {
                    List {
                        ForEach(projects) { project in
                            Button {
                                path.append(WatchRoute.project(project))
                            } label: {
                                WatchProjectRow(project: project)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Projects")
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

// MARK: - Project Row

private struct WatchProjectRow: View {
    let project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: project.icon)
                    .foregroundStyle(project.color)

                Text(project.name)
                    .font(.headline)
                    .lineLimit(1)

                Spacer(minLength: 4)
            }

            if project.totalTasksCount == 0 {
                Text("No tasks yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("**\(project.completedTasksCount)** of \(project.totalTasksCount) completed")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ProgressView(value: project.progress)
                    .tint(project.color)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    WatchProjectsScreen()
}
