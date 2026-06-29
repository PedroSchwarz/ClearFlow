//
//  TaskProgressWidget.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftData
import SwiftUI
import WidgetKit

// MARK: - Timeline Entry

struct TaskProgressEntry: TimelineEntry {
    let date: Date
    let completedCount: Int
    let totalCount: Int
    
    var progress: Double {
        totalCount > 0 ? Double(completedCount) / Double(totalCount) : 0
    }
}

// MARK: - Timeline Provider

struct TaskProgressProvider: TimelineProvider {
    func placeholder(in context: Context) -> TaskProgressEntry {
        TaskProgressEntry(date: .now, completedCount: 2, totalCount: 5)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (TaskProgressEntry) -> Void) {
        let entry = fetchEntry()
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<TaskProgressEntry>) -> Void) {
        let entry = fetchEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
    
    private func fetchEntry() -> TaskProgressEntry {
        let container = ModelContainerProvider.makeContainer()
        let context = ModelContext(container)
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: .now)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
        
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate<TaskItem> { task in
                task.dueDate >= startOfDay && task.dueDate < endOfDay && task.project == nil
            }
        )
        
        do {
            let tasks = try context.fetch(descriptor)
            let completedCount = tasks.filter(\.completed).count
            return TaskProgressEntry(date: .now, completedCount: completedCount, totalCount: tasks.count)
        } catch {
            return TaskProgressEntry(date: .now, completedCount: 0, totalCount: 0)
        }
    }
}

// MARK: - Widget Definition

struct TaskProgressWidget: Widget {
    let kind = "TaskProgressWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TaskProgressProvider()) { entry in
            TaskProgressWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Task Progress")
        .description("Track your daily task completion progress.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Widget View Router

struct TaskProgressWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: TaskProgressEntry
    
    var body: some View {
        switch family {
        case .accessoryCircular:
            AccessoryCircularView(entry: entry)
        case .accessoryRectangular:
            AccessoryRectangularView(entry: entry)
        case .accessoryInline:
            AccessoryInlineView(entry: entry)
        default:
            AccessoryCircularView(entry: entry)
        }
    }
}

// MARK: - Preview

#Preview(as: .accessoryCircular) {
    TaskProgressWidget()
} timeline: {
    TaskProgressEntry(date: .now, completedCount: 3, totalCount: 5)
}
