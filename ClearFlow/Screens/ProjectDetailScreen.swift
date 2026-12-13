import SwiftUI
import SwiftData

struct ProjectDetailScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Bindable var project: Project

    @State private var viewModel = ProjectDetailViewModel()

    let onRouteSelected: (Route) -> Void

    private var filteredTasks: [TaskItem] {
        viewModel.filteredTasks(from: project)
    }

    var body: some View {
        ScreenBackground {
            listContent
        }
        .searchable(text: $viewModel.search, prompt: "Search task by name...")
        .searchToolbarBehavior(.minimize)
        .toolbar {
            ToolbarItem {
                Button("Edit Project", systemImage: "pencil") {
                    onRouteSelected(.saveProject(project))
                }
            }
            ToolbarItem {
                Button("Add Task", systemImage: "plus") {
                    onRouteSelected(.saveTaskInProject(project))
                }
            }
        }
        .sheet(isPresented: $viewModel.showTagFilterSheet) {
            TagsSheet(
                canAddNewTag: false,
                initialTags: viewModel.filterTags,
                onSelected: { tags in
                    withAnimation {
                        viewModel.filterTags = tags
                    }
                }
            )
            .presentationDetents([.medium, .large])
        }
        .navigationTitle(project.name)
    }

    private var listContent: some View {
        ScrollViewReader { proxy in
                List {
                    progressHeader
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    
                    if project.notNullTasks.isEmpty == false {
                        HStack(spacing: .zero) {
                            HStack {
                                Text(viewModel.filterTags.isEmpty ? "All Tasks" : "Filtered Tasks")
                                    .font(.title3.bold())
                                    .contentTransition(.opacity)
                                    .accessibilityAddTraits(.isHeader)
                                
                                Text(filteredTasks.count, format: .number)
                                    .font(.headline.weight(.regular).monospaced())
                                    .contentTransition(.numericText())
                            }
                            
                            Spacer()
                            
                            Button("Filter by Tags", systemImage: differentiateWithoutColor && viewModel.filterTags.isEmpty == false ? "tag.fill" : "tag") {
                                viewModel.showTagFilterSheet = true
                            }
                            .labelStyle(.iconOnly)
                            .buttonBorderShape(.circle)
                            .buttonStyle(.glass)
                            .tint(viewModel.filterTags.isEmpty ? .primary : .green)
                            .accessibilityValue(viewModel.filterTags.isEmpty ? Text(verbatim: "") : Text("Filter active"))
                            
                            Button("Mind Map", systemImage: "point.3.connected.trianglepath.dotted") {
                                onRouteSelected(.mindMap(project))
                            }
                            .labelStyle(.iconOnly)
                            .buttonBorderShape(.circle)
                            .buttonStyle(.glass)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(.bottom, .zero)
                        
                        ForEach(filteredTasks) { task in
                            VStack(alignment: .leading, spacing: 8) {
                                Button {
                                    onRouteSelected(.task(task: task))
                                } label: {
                                    taskRow(task: task)
                                }
                                .buttonStyle(.plain)
                                .accessibilityValue(task.completed ? Text("Completed") : Text(verbatim: ""))
                                .accessibilityAction(named: "Move Up") { moveTask(task, by: -1) }
                                .accessibilityAction(named: "Move Down") { moveTask(task, by: 1) }
                                
                                if let dependency = task.firstIncompleteDependency {
                                    Button {
                                        withAnimation(reduceMotion ? nil : .smooth) {
                                            proxy.scrollTo(dependency.id, anchor: .top)
                                        }
                                    } label: {
                                        Label("Depends on: \(dependency.title)", systemImage: "lock.fill")
                                            .font(.caption)
                                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                                            .labelStyle(.titleOnly)
                                    }
                                    .buttonStyle(.glass)
                                    .tint(.orange)
                                }
                            }
                            .id(task.id)
                            .listRowBackground(Color.clear)
                        }
                        .onMove { viewModel.reorderTasks(from: $0, to: $1, project: project, context: modelContext) }
                        .onDelete(perform: deleteTasks(at:))
                    }
                }
                .contentMargins(.bottom, 16)
                .listStyle(.plain)
                .scrollIndicators(.hidden)
                .overlay {
                    if project.notNullTasks.isEmpty {
                        ContentUnavailableView {
                            Label("No tasks yet", systemImage: "checklist")
                        } description: {
                            Text("Add a task to start tracking progress for this project.")
                                .multilineTextAlignment(.center)
                        }
                    } else if filteredTasks.isEmpty {
                        ContentUnavailableView {
                            Label("No tasks found", systemImage: "tag.slash")
                        } description: {
                            Text("You have no tasks for the current tags and/or search term. Try removing some tags or clearing the search.")
                                .multilineTextAlignment(.center)
                        }
                    }
                }
                .task {
                    guard let target = project.firstIncompleteTask else { return }
                    try? await Task.sleep(for: .milliseconds(300))
                    withAnimation(reduceMotion ? nil : .smooth) {
                        proxy.scrollTo(target.id, anchor: .top)
                    }
                }
        }
    }

    private var progressHeader: some View {
        HStack(spacing: 20) {
            Image(systemName: project.icon)
                .font(.title3)
                .foregroundStyle(project.color)
                .frame(width: 48, height: 48)
                .background(
                    Circle()
                        .fill(project.color.opacity(0.15))
                )
                .glassEffect(in: .circle)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 8) {
                if project.totalTasksCount == 0 {
                    Text("No tasks yet")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                } else if project.completedTasksCount == project.totalTasksCount {
                    Text("All tasks completed")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                } else {
                    Text("**\(project.completedTasksCount)** of \(project.totalTasksCount) completed")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                
                ProgressView(value: project.progress)
                    .tint(project.color)
                    .scaleEffect(y: 1, anchor: .center)
                    .accessibilityHidden(true)
            }
            
            Text(project.progress, format: .percent.precision(.fractionLength(0)))
                .minimumScaleFactor(0.8)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .contentTransition(reduceMotion ? .identity : .numericText())
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(width: 48, height: 48)
                .overlay {
                    Circle()
                        .trim(from: 0, to: project.progress)
                        .stroke(lineWidth: 2)
                        .fill(project.color)
                        .rotationEffect(.degrees(270))
                }
                .glassEffect(in: .circle)
        }
        .accessibilityElement(children: .combine)
    }

    private func taskRow(task: TaskItem) -> some View {
        VStack(alignment: .leading) {
            HStack(alignment: .top, spacing: 8) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.completed)
                
                Spacer(minLength: 32)
                
                if task.hasAttachments {
                    Image(systemName: "paperclip")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16)
                        .accessibilityLabel("Has attachments")
                }
                
                if task.hasAudioRecording {
                    Image(systemName: "microphone.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 12)
                        .accessibilityLabel("Has audio note")
                }
                
                Image(systemName: "circle.fill")
                    .foregroundStyle(task.color)
                    .shadow(radius: 2)
                    .accessibilityHidden(true)
            }

            if task.notes.isEmpty == false {
                Text(task.attributedNotes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            if task.notNullTags.isEmpty == false {
                FlowLayout(spacing: 6) {
                    ForEach(task.notNullTags) { tag in
                        Text(tag.label)
                            .contrastAwareForeground(task.color)
                            .font(.caption)
                            .lineLimit(1)
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                            .background {
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(style: .init(lineWidth: 1))
                                    .fill(task.color)
                            }
                        
                    }
                }
                .padding(.top, 2)
            }
            
            if task.hasChecklistItems {
                ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                    .tint(.green)
                    .frame(width: 64)
                    .padding(.top, 8)
                    .accessibilityLabel("Checklist")
                    .accessibilityValue("\(Int(task.completedChecklistItems)) of \(Int(task.totalChecklistItems)) completed")
            }
        }
        .padding(.vertical, 8)
        .swipeActions(edge: .leading) {
            Button(task.completed ? "Mark Incomplete" : "Mark Complete",
                   systemImage: task.completed ? "xmark" : "checkmark") {
                viewModel.toggleCompleteTask(task: task, context: modelContext)
            }
            .tint(task.completed ? .orange : .green)

            Button("Edit", systemImage: "pencil") {
                onRouteSelected(.saveTask(task: task))
            }
            .tint(.blue)
        }
        .contentShape(.rect)
    }

    private func moveTask(_ task: TaskItem, by offset: Int) {
        let sorted = project.sortedTasks
        guard let index = sorted.firstIndex(where: { $0.id == task.id }) else { return }
        let target = index + offset
        guard sorted.indices.contains(target) else { return }
        viewModel.reorderTasks(from: IndexSet(integer: index), to: offset > 0 ? target + 1 : target, project: project, context: modelContext)
    }

    private func deleteTasks(at offsets: IndexSet) {
        for index in offsets {
            let task = filteredTasks[index]
            viewModel.deleteTask(task: task, context: modelContext)
        }
    }
}
