//
//  LiveActivityService.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import ActivityKit
import SwiftUI

@MainActor
final class LiveActivityService {
    static let shared = LiveActivityService()
    
    private init() {}
    
    // MARK: Start Activity
    
    /// Starts a Live Activity for the given task if conditions are met.
    func startActivity(for task: TaskItem, force: Bool = false) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard task.completed == false else { return }
        guard task.dueDate > .now else { return }
        
        // Don't start if due date is more than 8 hours away
        let eightHours: TimeInterval = 8 * 60 * 60
        guard task.dueDate.timeIntervalSince(.now) <= eightHours else { return }
        
        // End existing activity for this task if any
        endActivity(for: task.id)
        
        let attributes = TaskActivityAttributes(
            taskID: task.id.uuidString,
            taskTitle: task.title,
            dueDate: task.dueDate,
            colorRed: task.colorRed,
            colorGreen: task.colorGreen,
            colorBlue: task.colorBlue,
            colorAlpha: task.colorAlpha
        )
        
        let contentState = TaskActivityAttributes.ContentState(
            isCompleted: false,
            completedChecklistItems: Int(task.completedChecklistItems),
            totalChecklistItems: Int(task.totalChecklistItems),
            isOverdue: false
        )
        
        let content = ActivityContent(
            state: contentState,
            staleDate: task.dueDate
        )
        
        do {
            _ = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        } catch {
            print("Error starting Live Activity for task \(task.title): \(error)")
        }
    }
    
    // MARK: Update Activity
    
    /// Updates the Live Activity for a given task with new content state.
    func updateActivity(for task: TaskItem) {
        guard let activity = findActivity(for: task.id) else { return }
        
        let contentState = TaskActivityAttributes.ContentState(
            isCompleted: task.completed,
            completedChecklistItems: Int(task.completedChecklistItems),
            totalChecklistItems: Int(task.totalChecklistItems),
            isOverdue: task.isOverdue
        )
        
        let content = ActivityContent(
            state: contentState,
            staleDate: task.dueDate
        )
        
        Task {
            await activity.update(content)
        }
    }
    
    // MARK: End Activity
    
    /// Ends the Live Activity for a specific task by UUID (immediate dismissal).
    func endActivity(for taskID: UUID) {
        guard let activity = findActivity(for: taskID) else { return }
        
        let finalState = TaskActivityAttributes.ContentState(
            isCompleted: true,
            completedChecklistItems: 0,
            totalChecklistItems: 0,
            isOverdue: false
        )
        
        let content = ActivityContent(
            state: finalState,
            staleDate: .now
        )
        
        Task {
            await activity.end(content, dismissalPolicy: .immediate)
        }
    }
    
    /// Ends the Live Activity with a completed state, updating the UI first so the
    /// user sees the completed state before dismissal.
    func endActivityAsCompleted(for task: TaskItem) {
        guard let activity = findActivity(for: task.id) else { return }
        
        let finalState = TaskActivityAttributes.ContentState(
            isCompleted: true,
            completedChecklistItems: Int(task.completedChecklistItems),
            totalChecklistItems: Int(task.totalChecklistItems),
            isOverdue: false
        )
        
        let content = ActivityContent(
            state: finalState,
            staleDate: .now
        )
        
        Task {
            await activity.update(content)
            try? await Task.sleep(for: .seconds(2))
            await activity.end(content, dismissalPolicy: .default)
        }
    }
    
    // MARK: Restart Activity
    
    /// Ends the current activity and starts a new one with updated attributes.
    /// Used when the task title, due date, or color changes.
    func restartActivity(for task: TaskItem) {
        endActivity(for: task.id)
        startActivity(for: task)
    }
    
    // MARK: Auto-Start
    
    /// Starts a Live Activity for the most urgent upcoming task with notifications enabled.
    func startActivityForMostUrgentTask(from tasks: [TaskItem]) {
        let currentActivities = Activity<TaskActivityAttributes>.activities
        guard currentActivities.isEmpty else { return }
        
        let now = Date.now
        let eightHours: TimeInterval = 8 * 60 * 60
        
        let eligibleTask = tasks
            .filter { $0.completed == false }
            .filter { $0.notify }
            .filter { $0.dueDate > now }
            .filter { $0.dueDate.timeIntervalSince(now) <= eightHours }
            .sorted { $0.dueDate < $1.dueDate }
            .first
        
        if let task = eligibleTask {
            startActivity(for: task)
        }
    }
    
    // MARK: Check Active
    
    /// Returns true if there is an active Live Activity for the given task.
    func hasActiveActivity(for taskID: UUID) -> Bool {
        findActivity(for: taskID) != nil
    }
    
    // MARK: Private Helpers
    
    private func findActivity(for taskID: UUID) -> Activity<TaskActivityAttributes>? {
        let taskIDString = taskID.uuidString
        return Activity<TaskActivityAttributes>.activities.first { activity in
            activity.attributes.taskID == taskIDString
        }
    }
}
