//
//  ClearFlowShortcuts.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import AppIntents

struct ClearFlowShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTaskIntent(),
            phrases: [
                "Add a task in \(.applicationName)",
                "Create a task in \(.applicationName)",
                "New task in \(.applicationName)"
            ],
            shortTitle: "Add Task",
            systemImageName: "plus.circle"
        )
        AppShortcut(
            intent: ShowTodayTasksIntent(),
            phrases: [
                "Show today's tasks in \(.applicationName)",
                "What's on my list in \(.applicationName)",
                "Open \(.applicationName)"
            ],
            shortTitle: "Today's Tasks",
            systemImageName: "checklist"
        )
    }
}
