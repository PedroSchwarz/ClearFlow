//
//  TaskSnapshot.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftUI

/// Lightweight value type for passing task data to widget views.
/// Avoids threading issues with @Model classes in widget extensions.
struct TaskSnapshot: Identifiable {
    let id: UUID
    let title: String
    let completed: Bool
    let colorRed: Double
    let colorGreen: Double
    let colorBlue: Double
    let colorAlpha: Double
    
    var color: Color {
        Color(red: colorRed, green: colorGreen, blue: colorBlue, opacity: colorAlpha)
    }
    
    init(from task: TaskItem) {
        self.id = task.id
        self.title = task.title
        self.completed = task.completed
        self.colorRed = task.colorRed
        self.colorGreen = task.colorGreen
        self.colorBlue = task.colorBlue
        self.colorAlpha = task.colorAlpha
    }
    
    init(id: UUID = UUID(), title: String, completed: Bool, color: Color = .blue) {
        self.id = id
        self.title = title
        self.completed = completed
        self.colorRed = 0.2
        self.colorGreen = 0.5
        self.colorBlue = 1.0
        self.colorAlpha = 1.0
    }
}
