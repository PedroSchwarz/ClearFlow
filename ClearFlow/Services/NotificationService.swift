import Foundation
import UserNotifications
import SwiftData

final class NotificationService {
    static let shared = NotificationService()
    
    private let notificationCenter = UNUserNotificationCenter.current()
    
    private init() {}
    
    func requestAuthorization() async -> Bool {
        do {
            return try await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }
    
    /// Schedules a local notification 30 minutes before the task's due date.
    /// If the due date is less than 30 minutes away, the notification fires immediately.
    func scheduleTaskReminder(for task: TaskItem) async {
        if task.notify == false { return }
        
        let content = UNMutableNotificationContent()
        content.title = String(localized: "\(task.title) is due in the next 30 minutes")
        content.sound = .default
        
        let triggerDate = task.dueDate.addingTimeInterval(-30 * 60)
        let trigger: UNNotificationTrigger?
        
        if triggerDate > Date() {
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: triggerDate
            )
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        } else {
            // Due date is less than 30 minutes away — fire immediately
            trigger = nil
        }
        
        let request = UNNotificationRequest(
            identifier: taskReminderIdentifier(for: task.id),
            content: content,
            trigger: trigger
        )
        
        try? await notificationCenter.add(request)
    }
    
    /// Cancels a previously scheduled reminder for the given task.
    func cancelTaskReminder(for task: TaskItem) {
        if task.notify == false { return }
        notificationCenter.removePendingNotificationRequests(
            withIdentifiers: [taskReminderIdentifier(for: task.id)]
        )
    }
    
    private func taskReminderIdentifier(for taskId: UUID) -> String {
        "com.clearflow.taskReminder.\(taskId.uuidString)"
    }
}
