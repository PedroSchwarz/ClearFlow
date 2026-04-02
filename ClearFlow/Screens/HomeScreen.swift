//
//  HomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import SwiftData

enum Route: Hashable {
    case saveTask(task: TaskItem?)
    case task(task: TaskItem)
}

struct HomeScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    @Query private var tasks: [TaskItem]
    
    @State private var path = NavigationPath()
    
    @State private var search: String = ""
    
    private var filteredTasks: [TaskItem] {
        if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return tasks
        }
        
        return tasks.filter { $0.title.contains(search) }
    }
    
    private var completedTasksCount: Int {
        return tasks.filter(\.completed).count
    }
    
    init() {
        let start = Calendar.current.startOfDay(for: Date())
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start)!
        
        _tasks = Query(
            filter: #Predicate<TaskItem> { task in
                task.dueDate >= start && task.dueDate < end
            },
            sort: \TaskItem.dueDate,
            order: .forward
        )
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ScreenBackground {
                Group {
                    if tasks.isEmpty {
                        ContentUnavailableView {
                            Label("All clear for today", systemImage: "checkmark.circle")
                        } description: {
                            Text("You have no tasks scheduled.\nTake a moment to relax or plan ahead.")
                                .multilineTextAlignment(.center)
                        } actions: {
                            Button {
                                path.append(Route.saveTask(task: nil))
                            } label: {
                                Label("Add Task", systemImage: "plus")
                            }
                            .buttonStyle(.glass)
                        }
                        .padding()
                    } else {
                        List {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Current Progress")
                                    .font(.title3.bold())
                                
                                if completedTasksCount == tasks.count {
                                    Text("All tasks completed")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("**\(completedTasksCount)** of \(tasks.count) completed")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            
                            ForEach(filteredTasks) { task in
                                Button {
                                    path.append(Route.task(task: task))
                                } label: {
                                    VStack(alignment: .leading) {
                                        Text(task.title)
                                            .font(.title3)
                                            .foregroundStyle(task.completed ? .green : .primary)
                                        
                                        if task.notes.isEmpty == false {
                                            Text(task.notes)
                                                .font(.headline)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                        }
                                        
                                        HStack(spacing: 6) {
                                            Text("Due time:")
                                                .font(.system(size: 16))
                                                .foregroundStyle(.secondary)
                                            
                                            Text(task.dueDate, format: .dateTime.hour().minute())
                                                .font(.system(size: 16).bold())
                                            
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
                                        Button {
                                            toggleCompleteTask(task: task)
                                        } label: {
                                            Image(systemName: task.completed ? "return" : "checkmark")
                                        }
                                        .tint(task.completed ? .orange : .green)
                                        
                                        Button {
                                            path.append(Route.saveTask(task: task))
                                        } label: {
                                            Image(systemName: "pencil")
                                        }
                                        .tint(.blue)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                            .onDelete(perform: deleteTask(for:))
                            .listRowBackground(Color.clear)
                        }
                        .listStyle(.plain)
                        .scrollIndicators(.hidden)
                    }
                }
                .transition(.opacity)
            }
            .toolbar {
                ToolbarItem {
                    Button {
                        path.append(Route.saveTask(task: nil))
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .searchable(text: $search, prompt: "Search task by key...")
            .searchToolbarBehavior(.minimize)
            .navigationTitle("Tasks for Today")
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .saveTask(let task):
                    SaveTaskScreen(task: task)
                case .task(let task):
                    Text(task.title)
                }
            }
        }
    }
    
    // MARK: Toggle Complete Task
    
    private func toggleCompleteTask(task: TaskItem) {
        withAnimation {
            task.completed.toggle()
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error while toggling complete for task: \(error)")
        }
    }
    
    // MARK: Delete task
    
    private func deleteTask(for offsets: IndexSet) {
        for index in offsets {
            withAnimation {
                modelContext.delete(tasks[index])
            }
            
            do {
                try modelContext.save()
            } catch {
                print("Error while deleting task at index \(index): \(error)")
            }
        }
    }
}

#Preview {
    HomeScreen()
}
