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
        VStack {
            HStack(spacing: 8) {
                Circle()
                    .fill(context.attributes.color)
                    .frame(width: 10, height: 10)
                
                Text(context.attributes.taskTitle)
                    .font(.headline)
                    .lineLimit(1)
                
                Spacer()
                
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
                    .multilineTextAlignment(.trailing)
                    .frame(alignment: .trailing)
                }
            }
                
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    
                    Text(context.attributes.dueDate, format: .dateTime.hour().minute())
                        .font(.callout)
                }
                .foregroundStyle(.secondary)
                
                Spacer()
                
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
            
            Button(intent: ToggleTaskIntent(taskID: context.attributes.taskID)) {
                Label(context.state.isCompleted ? "Mark as Incomplete" : "Mark as Complete", systemImage: context.state.isCompleted ? "xmark.circle.fill" : "checkmark.circle")
                    .foregroundStyle(context.state.isCompleted ? .orange : .green)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
                    .background(Color(.systemGray6), in: .capsule)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .activityBackgroundTint(Color(.systemBackground).opacity(0.85))
        .activitySystemActionForegroundColor(.primary)
    }
}
