//
//  TodayTasksLargeView.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import AppIntents
import SwiftUI
import WidgetKit

struct TodayTasksLargeView: View {
    let entry: TodayTasksEntry
    
    private var progress: Double {
        entry.totalCount > 0 ? Double(entry.completedCount) / Double(entry.totalCount) : 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with progress
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 4)
                    
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Color.green, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(entry.completedCount)/\(entry.totalCount)")
                        .font(.caption.bold().monospacedDigit())
                }
                .frame(width: 40, height: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Tasks")
                        .font(.headline)
                    
                    Text("\(entry.completedCount) of \(entry.totalCount) completed")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            Divider()
            
            // Task list with interactive toggles
            if entry.tasks.isEmpty {
                Spacer()
                
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle")
                            .font(.title)
                            .foregroundStyle(.secondary)
                        Text("All clear for today")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                
                Spacer()
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(entry.tasks.prefix(6)) { task in
                        HStack(spacing: 10) {
                            Toggle(isOn: task.completed, intent: ToggleTaskIntent(taskID: task.id.uuidString)) {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(task.color)
                                        .frame(width: 8, height: 8)
                                    
                                    Text(task.title)
                                        .font(.callout)
                                        .lineLimit(1)
                                        .strikethrough(task.completed)
                                        .foregroundStyle(task.completed ? .secondary : .primary)
                                }
                            }
                            .toggleStyle(TaskToggleStyle())
                        }
                    }
                }
                
                if entry.tasks.count > 6 {
                    Text("+\(entry.tasks.count - 6) more")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
                
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Custom Toggle Style

struct TaskToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 10) {
            Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                .font(.body)
                .foregroundStyle(configuration.isOn ? .green : .secondary)
            
            configuration.label
        }
    }
}
