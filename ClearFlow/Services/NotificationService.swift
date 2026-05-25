import Foundation
import UserNotifications
import SwiftData

@MainActor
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
    
    /// Schedules a local notification before the task's due date.
    /// - 30+ minutes away: fires at exactly 30 minutes before due.
    /// - 5–29 minutes away: fires at 5 minutes before due.
    /// - Less than 5 minutes away: no notification scheduled.
    func scheduleTaskReminder(for task: TaskItem) async {
        if task.notify == false { return }
        
        let now = Date()
        let secondsUntilDue = task.dueDate.timeIntervalSince(now)
        
        // Don't schedule if the task is less than 5 minutes away
        guard secondsUntilDue >= 5 * 60 else { return }
        
        let content = UNMutableNotificationContent()
        content.sound = .default
        
        let trigger: UNNotificationTrigger
        if secondsUntilDue >= 30 * 60 {
            // Schedule for 30 minutes before due
            let triggerDate = task.dueDate.addingTimeInterval(-30 * 60)
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: triggerDate
            )
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            content.title = "\(task.title) is due in 30 minutes"
        } else {
            // Schedule for 5 minutes before due
            let fireIn = secondsUntilDue - (5 * 60)
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(fireIn, 1), repeats: false)
            content.title = "\(task.title) is due in 5 minutes"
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
    
    // MARK: Focus Timer Notifications
    
    func scheduleFocusTimerNotification(taskTitle: String, title: String, body: String, in timeInterval: TimeInterval) async {
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.title = title
        content.body = body
        
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(timeInterval, 1),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: focusTimerNotificationIdentifier,
            content: content,
            trigger: trigger
        )
        
        try? await notificationCenter.add(request)
    }
    
    func cancelFocusTimerNotification() {
        notificationCenter.removePendingNotificationRequests(
            withIdentifiers: [focusTimerNotificationIdentifier]
        )
    }
    
    private var focusTimerNotificationIdentifier: String {
        "com.clearflow.focusTimer"
    }
}
