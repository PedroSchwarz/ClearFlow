import EventKit
import SwiftUI

@MainActor
@Observable
final class CalendarService {
    static let shared = CalendarService()
    
    private let eventStore = EKEventStore()
    
    private(set) var isAuthorized: Bool = false
    
    private init() {
        checkAuthorizationStatus()
    }
    
    // MARK: Authorization
    
    func requestAccess() async -> Bool {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            isAuthorized = granted
            return granted
        } catch {
            isAuthorized = false
            return false
        }
    }
    
    func checkAuthorizationStatus() {
        let status = EKEventStore.authorizationStatus(for: .event)
        isAuthorized = status == .fullAccess
    }
    
    // MARK: Create
    
    func createEvent(for task: TaskItem) async throws -> String? {
        guard await ensureAccess() else { return nil }
        
        let event = EKEvent(eventStore: eventStore)
        configureEvent(event, from: task)
        
        try eventStore.save(event, span: .thisEvent)
        return event.eventIdentifier
    }
    
    // MARK: Update
    
    func updateEvent(for task: TaskItem) async throws {
        guard await ensureAccess() else { return }
        guard let eventIdentifier = task.eventIdentifier,
              let event = eventStore.event(withIdentifier: eventIdentifier) else { return }
        
        configureEvent(event, from: task)
        try eventStore.save(event, span: .thisEvent)
    }
    
    // MARK: Delete
    
    func deleteEvent(for task: TaskItem) async throws {
        guard let eventIdentifier = task.eventIdentifier,
              let event = eventStore.event(withIdentifier: eventIdentifier) else { return }
        
        try eventStore.remove(event, span: .thisEvent)
    }
    
    // MARK: Open in Calendar
    
    func openEventInCalendar(date: Date) {
        let interval = date.timeIntervalSinceReferenceDate
        if let url = URL(string: "calshow:\(interval)") {
            UIApplication.shared.open(url)
        }
    }
    
    // MARK: Access
    
    private func ensureAccess() async -> Bool {
        if isAuthorized { return true }
        return await requestAccess()
    }
    
    // MARK: Helpers
    
    private func configureEvent(_ event: EKEvent, from task: TaskItem) {
        event.title = task.title
        event.notes = task.notes.isEmpty ? nil : task.notes
        event.startDate = task.dueDate
        event.endDate = task.dueDate.addingTimeInterval(task.eventDuration * 3600)
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        // Set alarm matching notification logic
        event.alarms = nil
        if task.notify {
            let secondsUntilDue = task.dueDate.timeIntervalSince(.now)
            if secondsUntilDue >= 30 * 60 {
                event.addAlarm(EKAlarm(relativeOffset: -30 * 60)) // 30 min before
            } else if secondsUntilDue >= 5 * 60 {
                event.addAlarm(EKAlarm(relativeOffset: -5 * 60)) // 5 min before
            }
        }
    }
}
