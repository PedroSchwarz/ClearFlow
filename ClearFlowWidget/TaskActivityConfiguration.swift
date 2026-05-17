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
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    VStack {
                        HStack(spacing: 16) {
                            if context.state.totalChecklistItems > 0 {
                                HStack(spacing: 6) {
                                    Image(systemName: "checklist")
                                    
                                    Text("\(context.state.completedChecklistItems)/\(context.state.totalChecklistItems)")
                                        .monospacedDigit()
                                }
                                .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                
                                Text(context.attributes.dueDate, format: .dateTime.hour().minute())
                            }
                            .foregroundStyle(.secondary)
                        }
                        .font(.subheadline)
                        
                        Button(intent: ToggleTaskIntent(taskID: context.attributes.taskID)) {
                            Label(context.state.isCompleted ? "Mark as Incomplete" : "Mark as Incomplete", systemImage: context.state.isCompleted ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(context.state.isCompleted ? .orange : .green)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding()
                                .background(Color(.systemGray6), in: .capsule)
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
