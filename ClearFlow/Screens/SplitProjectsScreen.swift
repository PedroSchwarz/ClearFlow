import SwiftUI
import SwiftData

struct SplitProjectsScreen: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Project.createdAt, order: .reverse) private var projects: [Project]

    @State private var selectedRoute: Route? = nil
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private let columns: [GridItem] = [GridItem(.adaptive(minimum: 180), spacing: 16)]

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            ScreenBackground {
                ScrollView {
                    if projects.isEmpty {
                        emptyState
                            .padding(.top, 80)
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(projects) { project in
                                ProjectCardButton(project: project) {
                                    selectedRoute = .project(project)
                                }
                                .contextMenu {
                                    Button("Edit Project", systemImage: "pencil") {
                                        selectedRoute = .saveProject(project)
                                    }
                                    Button("Delete Project", systemImage: "trash", role: .destructive) {
                                        deleteProject(project)
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Projects")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {
                        selectedRoute = .settings
                    }
                }

                ToolbarItem {
                    Button("Add Project", systemImage: "plus") {
                        selectedRoute = .saveProject(nil)
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 420)
            .sidebarColumnBackground()
        } detail: {
            Group {
                if let route = selectedRoute {
                    detailContent(for: route)
                } else {
                    ContentUnavailableView(
                        "Select a Project",
                        systemImage: "folder",
                        description: Text("Choose a project from the sidebar to view its details.")
                    )
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .onChange(of: projects) {
            guard let route = selectedRoute else { return }
            switch route {
            case .project(let project), .saveProject(.some(let project)), .saveTaskInProject(let project):
                if !projects.contains(where: { $0.id == project.id }) {
                    selectedRoute = nil
                }
            default:
                break
            }
        }
        #if DEBUG
        .task {
            if let route = DemoData.projectsRoute(in: projects) { selectedRoute = route }
        }
        #endif
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No projects yet", systemImage: "folder")
        } description: {
            Text("Create a project to group related tasks together.")
                .multilineTextAlignment(.center)
        } actions: {
            Button("Create Project", systemImage: "plus") {
                selectedRoute = .saveProject(nil)
            }
            .buttonStyle(.glass)
            .tint(.green)
        }
    }

    @ViewBuilder
    private func detailContent(for route: Route) -> some View {
        switch route {
        case .project(let project):
            NavigationStack {
                ProjectDetailScreen(project: project) { selectedRoute = $0 }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") {
                                selectedRoute = nil
                            }
                        }
                    }
            }
        case .saveProject(let project):
            NavigationStack {
                SaveProjectScreen(project: project)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") {
                                selectedRoute = nil
                            }
                        }
                    }
            }
        case .saveTaskInProject(let project):
            NavigationStack {
                SaveTaskScreen(task: nil, project: project)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") {
                                selectedRoute = nil
                            }
                        }
                    }
            }
        case .mindMap(let project):
            NavigationStack {
                ProjectMindMapScreen(project: project) { selectedRoute = $0 }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") {
                                selectedRoute = nil
                            }
                        }
                    }
            }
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
        }
    }

    private func deleteProject(_ project: Project) {
        withAnimation {
            modelContext.delete(project)
        }
        do {
            try modelContext.save()
        } catch {
            print("Error deleting project: \(error)")
        }
    }
}

#Preview {
    SplitProjectsScreen()
}
