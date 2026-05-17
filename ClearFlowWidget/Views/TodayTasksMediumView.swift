//
//  TodayTasksMediumView.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftUI
import WidgetKit

struct TodayTasksMediumView: View {
    let entry: TodayTasksEntry
    
    private var progress: Double {
        entry.totalCount > 0 ? Double(entry.completedCount) / Double(entry.totalCount) : 0
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 5)
                
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                
                VStack(spacing: 2) {
                    Text("\(entry.completedCount)")
                        .font(.title3.bold().monospacedDigit())
                    
                    Text("of \(entry.totalCount)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 60, height: 60)
            
            // Task list
            VStack(alignment: .leading, spacing: 4) {
                if entry.tasks.isEmpty {
                    Text("All clear for today")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(entry.tasks.prefix(3)) { task in
                        HStack(spacing: 6) {
                            Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                                .foregroundStyle(task.completed ? .green : .secondary)
                            
                            Text(task.title)
                                .font(.caption)
                                .lineLimit(1)
                                .strikethrough(task.completed)
                                .foregroundStyle(task.completed ? .secondary : .primary)
                        }
                    }
                    
                    if entry.tasks.count > 3 {
                        Text("+\(entry.tasks.count - 3) more")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            Spacer(minLength: 0)
        }
    }
}
