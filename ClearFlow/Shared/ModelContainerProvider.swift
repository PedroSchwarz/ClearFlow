//
//  ModelContainerProvider.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftData

enum ModelContainerProvider {
    nonisolated static func makeContainer() -> ModelContainer {
        let schema = Schema([TaskItem.self, Checklist.self, Tag.self, Project.self])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            groupContainer: .identifier("group.br.com.pedroschwarz.ClearFlow"),
            cloudKitDatabase: .automatic
        )
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }
}
