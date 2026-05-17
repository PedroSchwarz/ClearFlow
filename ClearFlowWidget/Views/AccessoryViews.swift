//
//  AccessoryViews.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftUI
import WidgetKit

// MARK: - Accessory Circular

struct AccessoryCircularView: View {
    let entry: TaskProgressEntry
    
    var body: some View {
        Gauge(value: entry.progress) {
            Image(systemName: "checklist")
                .font(.caption)
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }
}

// MARK: - Accessory Rectangular

struct AccessoryRectangularView: View {
    let entry: TaskProgressEntry
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Tasks")
                .font(.headline)
                .widgetAccentable()
            
            ProgressView(value: entry.progress)
            
            Text("\(entry.completedCount) of \(entry.totalCount) done")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Accessory Inline

struct AccessoryInlineView: View {
    let entry: TaskProgressEntry
    
    var body: some View {
        Label("\(entry.completedCount)/\(entry.totalCount) tasks done", systemImage: "checklist")
    }
}
