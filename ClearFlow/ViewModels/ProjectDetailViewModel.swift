import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class ProjectDetailViewModel {
    var search: String = ""
    var showTagFilterSheet: Bool = false
    var filterTags: [Tag] = []

    private let notificationService: NotificationService
    private let calendarService: CalendarService

    init(notificationService: NotificationService? = nil, calendarService: CalendarService? = nil) {
        self.notificationService = notificationService ?? NotificationService.shared
        self.calendarService = calendarService ?? CalendarService.shared
    }

    func filteredTasks(from project: Project) -> [TaskItem] {
        let sorted = project.sortedTasks
        let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let searched = trimmed.isEmpty
            ? sorted
            : sorted.filter { $0.title.localizedCaseInsensitiveContains(trimmed) }
        guard filterTags.isEmpty == false else { return searched }
        return searched.filter { task in
            filterTags.contains(where: { task.notNullTags.contains($0) })
        }
    }

    func toggleCompleteTask(task: TaskItem, context: ModelContext) {
        withAnimation {
            task.completed.toggle()
            if task.completed {
                task.completedAt = .now
                notificationService.cancelTaskReminder(for: task)
            } else {
                task.completedAt = nil
            }
        }

        do {
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while toggling complete for project task: \(error)")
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
            print("Error while deleting project task: \(error)")
        }
    }

    func reorderTasks(from source: IndexSet, to destination: Int, project: Project, context: ModelContext) {
        var sorted = project.sortedTasks
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, task) in sorted.enumerated() {
            task.order = index + 1
        }

        do {
            try context.save()
        } catch {
            print("Error while reordering project tasks: \(error)")
        }
    }
}
