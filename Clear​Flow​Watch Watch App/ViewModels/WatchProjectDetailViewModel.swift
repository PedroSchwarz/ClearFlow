//
//  WatchProjectDetailViewModel.swift
//  ClearFlowWatch Watch App
//

import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class WatchProjectDetailViewModel {
    private let notificationService: NotificationService

    init(notificationService: NotificationService? = nil) {
        self.notificationService = notificationService ?? NotificationService.shared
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
        } catch {
            print("Error while toggling complete for project task: \(error)")
        }
    }
}
