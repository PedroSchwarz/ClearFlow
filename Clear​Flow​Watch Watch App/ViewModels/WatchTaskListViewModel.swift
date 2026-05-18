//
//  WatchTaskListViewModel.swift
//  ClearFlowWatch Watch App
//

import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class WatchTaskListViewModel {
    var query: String = ""
    var showScrollToBottom: Bool = false
    
    private let notificationService: NotificationService
    
    init(notificationService: NotificationService? = nil) {
        self.notificationService = notificationService ?? NotificationService.shared
    }
    
    // MARK: Derived State
    
    func filteredTasks(from tasks: [TaskItem]) -> [TaskItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return tasks }
        return tasks.filter { $0.title.localizedStandardContains(trimmed) }
    }
    
    func groupedTasks(from tasks: [TaskItem]) -> [(date: Date, tasks: [TaskItem])] {
        let filtered = filteredTasks(from: tasks)
        return Dictionary(grouping: filtered) { task in
            Calendar.current.startOfDay(for: task.dueDate)
        }
        .map { (date: $0.key, tasks: $0.value) }
        .sorted { $0.date < $1.date }
    }
    
    func closestDateToNow(from tasks: [TaskItem]) -> Date? {
        let groups = groupedTasks(from: tasks)
        let today = Calendar.current.startOfDay(for: .now)
        return groups.first { $0.date >= today }?.date ?? groups.last?.date
    }
    
    func completedTasksCount(from tasks: [TaskItem]) -> Int {
        tasks.count(where: \.completed)
    }
    
    func sectionTitle(for date: Date) -> String {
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
    
    // MARK: Actions
    
    func toggleCompleteTask(task: TaskItem, context: ModelContext) {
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
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while toggling complete for task: \(error)")
        }
    }
    
    func deleteTask(task: TaskItem, context: ModelContext) {
        notificationService.cancelTaskReminder(for: task)
        
        withAnimation {
            context.delete(task)
        }
        
        do {
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while deleting task: \(error)")
        }
    }
}
