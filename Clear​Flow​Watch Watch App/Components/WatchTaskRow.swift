//
//  WatchTaskRow.swift
//  ClearFlowWatch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import SwiftUI

struct WatchTaskRow: View {
    let task: TaskItem
    var hideDueDate: Bool = false
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .top) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.completed)
                
                Spacer(minLength: 4)
                
                Image(systemName: "circle.fill")
                    .foregroundStyle(task.color)
                    .shadow(radius: 2)
                    .accessibilityHidden(true)
            }
            
            if !task.notes.isEmpty {
                Text(task.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            if hideDueDate == false {
                HStack(spacing: 6) {
                    if task.completed {
                        Text("Completed")
                            .font(.footnote)
                            .foregroundStyle(.green)
                    } else {
                        Text("Due time:")
                            .font(.footnote)
                        
                        Text(task.dueDate, format: .dateTime.hour().minute())
                            .font(.footnote.bold())
                            .foregroundStyle(task.isOverdue ? .red : .primary)
                    }
                }
                .padding(.top, 4)
            } else if task.completed {
                Text("Completed")
                    .font(.footnote)
                    .foregroundStyle(.green)
                    .padding(.top, 4)
            }
            
            if task.hasChecklistItems {
                ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                    .tint(.green)
                    .frame(maxWidth: 125)
                    .padding(.bottom, 4)
            }
        }
    }
}
