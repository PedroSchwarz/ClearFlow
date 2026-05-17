//
//  TodayTasksSmallView.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftUI
import WidgetKit

struct TodayTasksSmallView: View {
    let entry: TodayTasksEntry
    
    private var progress: Double {
        entry.totalCount > 0 ? Double(entry.completedCount) / Double(entry.totalCount) : 0
    }
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 6)
                
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: progress)
                
                VStack(spacing: 2) {
                    Text("\(entry.completedCount)")
                        .font(.title2.bold().monospacedDigit())
                    
                    Text("of \(entry.totalCount)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 70, height: 70)
            
            Text("Today's Tasks")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
