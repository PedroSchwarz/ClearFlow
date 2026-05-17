//
//  TaskActivityAttributes.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues.
//

import ActivityKit
import SwiftUI

struct TaskActivityAttributes: ActivityAttributes {
    // MARK: Static Data (set once when activity starts)
    
    /// The task's UUID string for identification
    var taskID: String
    
    /// The task title
    var taskTitle: String
    
    /// The task's due date (used for timer display)
    var dueDate: Date
    
    /// Task color as RGBA components (Color is not Codable)
    var colorRed: Double
    var colorGreen: Double
    var colorBlue: Double
    var colorAlpha: Double
    
    /// Convenience computed property for SwiftUI Color
    var color: Color {
        Color(red: colorRed, green: colorGreen, blue: colorBlue, opacity: colorAlpha)
    }
    
    // MARK: Content State (can be updated)
    
    struct ContentState: Codable, Hashable {
        /// Whether the task has been completed
        var isCompleted: Bool
        
        /// Checklist progress: completed count
        var completedChecklistItems: Int
        
        /// Checklist progress: total count
        var totalChecklistItems: Int
        
        /// Whether the task is overdue
        var isOverdue: Bool
    }
}
