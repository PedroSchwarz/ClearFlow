//
//  Task.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import Foundation
import SwiftData

@Model
final class TaskItem: Identifiable {
    var id: UUID = UUID()
    var title: String = ""
    var notes: String = ""
    @Attribute(.externalStorage) var image: Data?
    var dueDate: Date = Date()
    var completed: Bool = false
    var completedAt: Date? = nil
    var createdAt: Date = Date()
    
    @Relationship(deleteRule: .cascade, inverse: \Checklist.task)
    var checklistItems: [Checklist] = []
    
    var hasChecklistItems: Bool {
        checklistItems.isEmpty == false
    }
    
    var completedChecklistItems: CFloat {
        CFloat(checklistItems.filter(\.completed).count)
    }
    
    var totalChecklistItems: CFloat {
        CFloat(checklistItems.count)
    }
    
    init(
        title: String,
        notes: String,
        dueDate: Date,
        image: Data?,
        checklist: [Checklist]
    ) {
        self.id = UUID()
        self.title = title
        self.notes = notes
        self.image = image
        self.dueDate = dueDate
        self.completed = false
        self.completedAt = nil
        self.createdAt = .now
    }
}
