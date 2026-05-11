//
//  ToggleTaskIntent.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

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

        return .result()
    }
}
