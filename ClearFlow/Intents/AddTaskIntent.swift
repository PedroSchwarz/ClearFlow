//
//  AddTaskIntent.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import AppIntents
import SwiftData
import WidgetKit

struct AddTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Task"
    static var description = IntentDescription("Add a new task to ClearFlow")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Title")
    var title: String

    @Parameter(title: "Due Date")
    var dueDate: Date?

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let container = ModelContainerProvider.makeContainer()
        let context = ModelContext(container)

        let task = TaskItem(
            title: title,
            notes: "",
            dueDate: dueDate ?? .now,
            notify: false
        )

        context.insert(task)
        try context.save()

        WidgetCenter.shared.reloadAllTimelines()

        return .result(value: "Added '\(title)' to ClearFlow")
    }
}
