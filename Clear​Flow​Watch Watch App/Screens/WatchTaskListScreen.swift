//
//  WatchTaskListScreen.swift
//  Clear​Flow​Watch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import SwiftUI
import SwiftData
import WidgetKit

enum WatchRoute: Hashable {
    case taskDetails(TaskItem)
}

struct WatchTaskListScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.dueDate, order: .forward) private var tasks: [TaskItem]
    
    @State private var path = NavigationPath()
    
    @State private var query: String = ""
    
    @State private var showScrollToBottom: Bool = false
    
    private let notificationService: NotificationService = .shared
    
    private var completedTasksCount: Int { tasks.filter(\.completed).count }
    
    private var totalTasksCount: Int { tasks.count }
    
    private var filteredTasks: [TaskItem] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return tasks }
        return tasks.filter { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().contains(query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) }
    }
    
    private var groupedTasks: [(date: Date, tasks: [TaskItem])] {
        let grouped = Dictionary(grouping: filteredTasks) { task in
            Calendar.current.startOfDay(for: task.dueDate)
        }
        
        return grouped
            .map { (date: $0.key, tasks: $0.value) }
            .sorted { $0.date < $1.date }
    }
    
    private var closestDateToNow: Date? {
        let today = Calendar.current.startOfDay(for: .now)
        
        return groupedTasks.first(where: {
            $0.date >= today
        })?.date ?? groupedTasks.last?.date
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
                List {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Current Progress")
                            .font(.title3.bold())
                        
                        if completedTasksCount == totalTasksCount {
                            Text("All tasks completed")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("**\(completedTasksCount)** of \(totalTasksCount) completed")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .id("top")
                    .onAppear { showScrollToBottom = true }
                    .onDisappear { showScrollToBottom = false }
                    
                    ForEach(groupedTasks, id: \.date) { section in
                        Section {
                            ForEach(section.tasks) { task in
                                Button {
                                    path.append(WatchRoute.taskDetails(task))
                                } label: {
                                    VStack(alignment: .leading) {
                                        HStack(alignment: .top) {
                                            Text(task.title)
                                                .font(.headline)
                                                .strikethrough(task.completed)
                                            
                                            Spacer(minLength: 4 )
                                            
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
                                        }
                                        .padding(.top, 4)
                                        
                                        if task.hasChecklistItems {
                                            ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                                                .tint(.green)
                                                .frame(maxWidth: 125)
                                                .padding(.bottom, 4)
                                        }
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button(task.completed ? "Mark Incomplete" : "Mark Complete",
                                               systemImage: task.completed ? "xmark" : "checkmark") {
                                            toggleCompleteTask(task: task)
                                        }
                                               .tint(task.completed ? .orange : .green)
                                    }
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                            }
                            .onDelete(perform: deleteTask(for:))
                        } header: {
                            Text(sectionTitle(for: section.date))
                                .font(.title3)
                        }
                        .id(section.date)
                    }
                    .toolbar {
                        if showScrollToBottom {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Scroll to latest task", systemImage: "chevron.down") {
                                    withAnimation(.easeInOut) {
                                        proxy.scrollTo(closestDateToNow, anchor: .top)
                                    }
                                }
                                .labelStyle(.iconOnly)
                            }
                        }
                    }
                }
                .onAppear {
                    guard let closestDateToNow else { return }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation(.easeInOut) {
                            proxy.scrollTo(closestDateToNow, anchor: .top)
                        }
                    }
                }
            }
            .searchable(text: $query)
            .navigationDestination(for: WatchRoute.self) { route in
                switch route {
                case .taskDetails(let task):
                    WatchTaskDetailScreen(task: task)
                }
            }
        }
    }
    
    // MARK: Section Title
    
    private func sectionTitle(for date: Date) -> String {
        let calendar = Calendar.current
        
        if calendar.isDateInToday(date) {
            return "Today"
        }
        
        if calendar.isDateInTomorrow(date) {
            return "Tomorrow"
        }
        
        if calendar.isDateInYesterday(date) {
            return "Yesterday"
        }
        
        return date.formatted(.dateTime.day().month().year())
    }
    
    // MARK: Toggle Complete Task
    
    private func toggleCompleteTask(task: TaskItem) {
        withAnimation {
            task.completed.toggle()
            if task.completed {
                task.completedAt = .now
                notificationService.cancelTaskReminder(for: task)
            } else {
                task.completedAt = nil
                Task {
                    await notificationService.scheduleTaskReminder(for: task)
                }
            }
        }
        
        do {
            try modelContext.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while toggling complete for task: \(error)")
        }
    }
    
    // MARK: Delete task
    
    private func deleteTask(for offsets: IndexSet) {
        for index in offsets {
            let task = filteredTasks[index]
            
            notificationService.cancelTaskReminder(for: task)
            
            withAnimation {
                modelContext.delete(task)
            }
            
            do {
                try modelContext.save()
                WidgetCenter.shared.reloadAllTimelines()
            } catch {
                print("Error while deleting task: \(error)")
            }
        }
    }
}

#Preview {
    WatchTaskListScreen()
}
