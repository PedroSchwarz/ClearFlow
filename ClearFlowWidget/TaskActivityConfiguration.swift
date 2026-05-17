//
//  TaskActivityConfiguration.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct TaskActivityConfiguration: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TaskActivityAttributes.self) { context in
            // MARK: Lock Screen / Banner Presentation
            TaskActivityLockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // MARK: Expanded Presentation
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(context.attributes.color)
                            .frame(width: 12, height: 12)
                        
                        Text(context.attributes.taskTitle)
                            .font(.headline)
                            .lineLimit(1)
                    }
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.title2)
                    } else if context.state.isOverdue {
                        Text("Overdue")
                            .font(.caption.bold())
                            .foregroundStyle(.red)
                    } else {
                        Text(
                            timerInterval: Date.now...context.attributes.dueDate,
                            countsDown: true
                        )
                        .font(.title3.monospacedDigit().bold())
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 16) {
                        if context.state.totalChecklistItems > 0 {
                            HStack(spacing: 6) {
                                Image(systemName: "checklist")
                                    .font(.caption)
                                
                                Text("\(context.state.completedChecklistItems)/\(context.state.totalChecklistItems)")
                                    .font(.caption.monospacedDigit())
                            }
                            .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.caption)
                            
                            Text(context.attributes.dueDate, format: .dateTime.hour().minute())
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                        
                        Button(intent: ToggleTaskIntent(taskID: context.attributes.taskID)) {
                            Image(systemName: context.state.isCompleted ? "xmark.circle.fill" : "checkmark.circle")
                                .font(.title2)
                                .foregroundStyle(context.state.isCompleted ? .orange : .green)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } compactLeading: {
                // MARK: Compact Leading
                Circle()
                    .fill(context.attributes.color)
                    .frame(width: 12, height: 12)
                    .padding(.leading, 4)
            } compactTrailing: {
                // MARK: Compact Trailing
                if context.state.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else if context.state.isOverdue {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.red)
                } else {
                    Text(
                        timerInterval: Date.now...context.attributes.dueDate,
                        countsDown: true
                    )
                    .monospacedDigit()
                    .font(.caption2)
                    .frame(maxWidth: 48)
                }
            } minimal: {
                // MARK: Minimal
                if context.state.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Text(
                        timerInterval: Date.now...context.attributes.dueDate,
                        countsDown: true
                    )
                    .monospacedDigit()
                    .font(.caption2)
                }
            }
        }
    }
}
