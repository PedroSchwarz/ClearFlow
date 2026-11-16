import SwiftUI
import SwiftData

struct ProjectsScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Query(sort: \Project.createdAt, order: .reverse) private var projects: [Project]

    @State private var path = NavigationPath()

    private var columns: [GridItem] {
        let minWidth: CGFloat = horizontalSizeClass == .regular ? 200 : 160
        return [GridItem(.adaptive(minimum: minWidth), spacing: 16)]
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScreenBackground {
                ScrollView {
                    if projects.isEmpty {
                        emptyState
                            .padding(.top, 80)
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(projects) { project in
                                ProjectCardButton(project: project) {
                                    path.append(Route.project(project))
                                }
                                .contextMenu {
                                    Button("Edit Project", systemImage: "pencil") {
                                        path.append(Route.saveProject(project))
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
                .contentMargins(.bottom, 16)
                .scrollIndicators(.hidden)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") {
                        path.append(Route.settings)
                    }
                }

                ToolbarItem {
                    Button("Add Project", systemImage: "plus") {
                        path.append(Route.saveProject(nil))
                    }
                }
            }
            .navigationTitle("Projects")
            #if DEBUG
            .task {
                if path.isEmpty, let route = DemoData.projectsRoute(in: projects) { path.append(route) }
            }
            #endif
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .project(let project):
                    ProjectDetailScreen(project: project) { path.append($0) }
                case .saveProject(let project):
                    SaveProjectScreen(project: project)
                case .saveTaskInProject(let project):
                    SaveTaskScreen(task: nil, project: project)
                case .mindMap(let project):
                    ProjectMindMapScreen(project: project) { path.append($0) }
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
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No projects yet", systemImage: "folder")
        } description: {
            Text("Create a project to group related tasks together.")
                .multilineTextAlignment(.center)
        } actions: {
            Button("Create Project", systemImage: "plus") {
                path.append(Route.saveProject(nil))
            }
            .buttonStyle(.glass)
            .tint(.green)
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
    ProjectsScreen()
}
