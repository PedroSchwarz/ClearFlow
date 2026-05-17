//
//  TaskChecklist.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import Foundation
import SwiftData

@Model
final class Checklist: Identifiable {
    var id: UUID = UUID()
    var task: TaskItem?
    var title: String = ""
    var order: Int = 0
    var completed: Bool = false
    var completedAt: Date? = nil
    var createdAt: Date = Date()
    
    init(title: String, order: Int) {
        self.title = title
        self.order = order
        self.completed = false
        self.completedAt = nil
        self.createdAt = .now
    }
    
    #Index<Checklist>([\.order])
}
