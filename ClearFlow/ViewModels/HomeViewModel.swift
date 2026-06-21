//
//  HomeViewModel.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 09/05/26.
//

import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class HomeViewModel {
    var selectedDate: Date = .now
    var search: String = ""
    var showAISuggestions: Bool = false
    var showScrollToTop: Bool = false
    var showTagFilterSheet: Bool = false
    var filterTags: [Tag] = []
    var showFullCalendarView: Bool = false
    
    private let notificationService: NotificationService
    private let calendarService: CalendarService
    
    init(notificationService: NotificationService? = nil, calendarService: CalendarService? = nil) {
        self.notificationService = notificationService ?? NotificationService.shared
        self.calendarService = calendarService ?? CalendarService.shared
    }
    
    // MARK: Derived State
    
    func selectedDateTasks(from tasks: [TaskItem]) -> [TaskItem] {
        tasks.filter { Calendar.current.isDate($0.dueDate, inSameDayAs: selectedDate) }
    }
    
    func filteredTasks(from tasks: [TaskItem]) -> [TaskItem] {
        let dayTasks = selectedDateTasks(from: tasks)
        let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let searched = trimmed.isEmpty
            ? dayTasks
            : dayTasks.filter { $0.title.localizedCaseInsensitiveContains(trimmed) }
        guard filterTags.isEmpty == false else { return searched }
        return searched.filter { task in
            filterTags.contains(where: { task.notNullTags.contains($0) })
        }
    }
    
    func completedTasksCount(from tasks: [TaskItem]) -> Int {
        selectedDateTasks(from: tasks).filter(\.completed).count
    }
    
    func totalTasksCount(from tasks: [TaskItem]) -> Int {
        selectedDateTasks(from: tasks).count
    }
    
    func tasksPerDay(from tasks: [TaskItem]) -> [Date: [TaskItem]] {
        Dictionary(grouping: tasks, by: { Calendar.current.startOfDay(for: $0.dueDate) })
    }
    
    func hasReachedTasksLimit(from tasks: [TaskItem], isPremium: Bool) -> Bool {
        isPremium == false && selectedDateTasks(from: tasks).count >= 10
    }
    
    var isSelectedDateToday: Bool {
        Calendar.current.isDate(selectedDate, inSameDayAs: .now)
    }
    
    var selectedDateString: String {
        DateFormatter.localizedString(from: selectedDate, dateStyle: .medium, timeStyle: .none)
    }
    
    var allClearTitle: String {
        isSelectedDateToday ? "today" : selectedDateString
    }
    
    var title: LocalizedStringResource {
        isSelectedDateToday ? "Tasks for Today" : "Tasks for \(selectedDateString)"
    }
    
    // MARK: Actions
    
    func selectDate(_ date: Date) {
        selectedDate = date
    }
    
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
            if task.addToCalendar {
                Task {
                    try? await calendarService.updateEvent(for: task)
                }
            }
        } catch {
            print("Error while toggling complete for task: \(error)")
        }
    }
    
    func deleteTask(task: TaskItem, context: ModelContext) {
        notificationService.cancelTaskReminder(for: task)
        
        if task.addToCalendar {
            Task {
                try? await calendarService.deleteEvent(for: task)
            }
        }
        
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
