//
//  ShowTodayTasksIntent.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import AppIntents

struct ShowTodayTasksIntent: AppIntent {
    static var title: LocalizedStringResource = "Show Today's Tasks"
    static var description = IntentDescription("Open ClearFlow and show today's tasks")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}
