//
//  ToggleTaskIntent.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import ActivityKit
import AppIntents
import SwiftData
import WidgetKit

struct ToggleTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Task"
    static var description = IntentDescription("Mark a task as complete or incomplete in ClearFlow")

    @Parameter(title: "Task ID")
    var taskID: String

    init() {}

    init(taskID: String) {
        self.taskID = taskID
    }

    func perform() async throws -> some IntentResult {
        let container = ModelContainerProvider.makeContainer()
        let context = ModelContext(container)

        guard let uuid = UUID(uuidString: taskID) else {
            return .result()
        }

        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate { $0.id == uuid }
        )

        guard let task = try context.fetch(descriptor).first else {
            return .result()
        }

        task.completed.toggle()
        task.completedAt = task.completed ? .now : nil
        try context.save()

        WidgetCenter.shared.reloadAllTimelines()

        // Update the Live Activity to reflect the new state
        if let activity = Activity<TaskActivityAttributes>.activities.first(where: {
            $0.attributes.taskID == taskID
        }) {
            let updatedState = TaskActivityAttributes.ContentState(
                isCompleted: task.completed,
                completedChecklistItems: Int(task.completedChecklistItems),
                totalChecklistItems: Int(task.totalChecklistItems),
                isOverdue: task.isOverdue
            )

            if task.completed {
                // Update first so the UI shows "completed", then end after a delay
                let content = ActivityContent(state: updatedState, staleDate: .now)
                await activity.update(content)
                try? await Task.sleep(for: .seconds(2))
                await activity.end(content, dismissalPolicy: .default)
            } else {
                let content = ActivityContent(state: updatedState, staleDate: task.dueDate)
                await activity.update(content)
            }
        }

        return .result()
    }
}
