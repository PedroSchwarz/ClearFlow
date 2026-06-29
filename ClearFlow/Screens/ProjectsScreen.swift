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
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .project(let project):
                    ProjectDetailScreen(project: project) { path.append($0) }
                case .saveProject(let project):
                    SaveProjectScreen(project: project)
                case .saveTaskInProject(let project):
                    SaveTaskScreen(task: nil, project: project)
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

    private func projectCard(project: Project) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: project.icon)
                    .font(.title2)
                    .foregroundStyle(project.color)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(project.color.opacity(0.15))
                    )

                Spacer()

                Text("\(project.completedTasksCount)/\(project.totalTasksCount)")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            Text(project.name)
                .font(.headline)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            ProgressView(value: project.progress)
                .tint(project.color)
        }
        .padding()
        .frame(minHeight: 140, alignment: .topLeading)
        .background(Color(.systemGray6), in: .rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(project.color.opacity(0.3), lineWidth: 1)
        )
        .contentShape(.rect)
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
