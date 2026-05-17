//
//  TaskActivityLockScreenView.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct TaskActivityLockScreenView: View {
    let context: ActivityViewContext<TaskActivityAttributes>
    
    var body: some View {
        HStack(spacing: 16) {
            // Left: Task color + title + due time
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(context.attributes.color)
                        .frame(width: 10, height: 10)
                    
                    Text(context.attributes.taskTitle)
                        .font(.headline)
                        .lineLimit(1)
                }
                
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.caption2)
                        
                        Text(context.attributes.dueDate, format: .dateTime.hour().minute())
                            .font(.callout)
                    }
                    .foregroundStyle(.secondary)
                    
                    if context.state.totalChecklistItems > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "checklist")
                                .font(.caption2)
                            
                            Text("\(context.state.completedChecklistItems)/\(context.state.totalChecklistItems)")
                                .font(.callout.monospacedDigit())
                        }
                        .foregroundStyle(.secondary)
                    }
                }
            }
            
            Spacer()
            
            // Right: Countdown or status + complete button
            VStack(alignment: .trailing, spacing: 8) {
                if context.state.isCompleted {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .font(.callout.bold())
                        .foregroundStyle(.green)
                } else if context.state.isOverdue {
                    Label("Overdue", systemImage: "exclamationmark.circle.fill")
                        .font(.callout.bold())
                        .foregroundStyle(.red)
                } else {
                    Text(
                        timerInterval: Date.now...context.attributes.dueDate,
                        countsDown: true
                    )
                    .font(.title2.monospacedDigit().bold())
                }
                
                Button(intent: ToggleTaskIntent(taskID: context.attributes.taskID)) {
                    Image(systemName: context.state.isCompleted ? "xmark.circle" : "checkmark.circle")
                        .font(.title3)
                        .foregroundStyle(context.state.isCompleted ? .orange : .green)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .activityBackgroundTint(Color(.systemBackground).opacity(0.85))
        .activitySystemActionForegroundColor(.primary)
    }
}
