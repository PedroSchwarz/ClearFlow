//
//  TodayTasksWidget.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftData
import SwiftUI
import WidgetKit

// MARK: - Timeline Entry

struct TodayTasksEntry: TimelineEntry {
    let date: Date
    let tasks: [TaskSnapshot]
    let completedCount: Int
    let totalCount: Int
}

// MARK: - Timeline Provider

struct TodayTasksProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayTasksEntry {
        TodayTasksEntry(
            date: .now,
            tasks: [
                TaskSnapshot(title: "Morning standup", completed: true),
                TaskSnapshot(title: "Review pull requests", completed: false),
                TaskSnapshot(title: "Write documentation", completed: false)
            ],
            completedCount: 1,
            totalCount: 3
        )
    }
    
    func getSnapshot(in context: Context, completion: @escaping (TodayTasksEntry) -> Void) {
        let entry = fetchEntry()
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayTasksEntry>) -> Void) {
        let entry = fetchEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
    
    private func fetchEntry() -> TodayTasksEntry {
        let container = ModelContainerProvider.makeContainer()
        let context = ModelContext(container)
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: .now)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
        
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate<TaskItem> { task in
                task.dueDate >= startOfDay && task.dueDate < endOfDay && task.project == nil
            },
            sortBy: [SortDescriptor(\.dueDate, order: .forward)]
        )
        
        do {
            let tasks = try context.fetch(descriptor)
            let snapshots = tasks.map { TaskSnapshot(from: $0) }
            let completedCount = tasks.filter(\.completed).count
            
            return TodayTasksEntry(
                date: .now,
                tasks: snapshots,
                completedCount: completedCount,
                totalCount: tasks.count
            )
        } catch {
            return TodayTasksEntry(date: .now, tasks: [], completedCount: 0, totalCount: 0)
        }
    }
}

// MARK: - Widget Definition

struct TodayTasksWidget: Widget {
    let kind = "TodayTasksWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayTasksProvider()) { entry in
            TodayTasksWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Today's Tasks")
        .description("See your tasks for today at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Widget View Router

struct TodayTasksWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: TodayTasksEntry
    
    var body: some View {
        switch family {
        case .systemSmall:
            TodayTasksSmallView(entry: entry)
        case .systemMedium:
            TodayTasksMediumView(entry: entry)
        case .systemLarge:
            TodayTasksLargeView(entry: entry)
        default:
            TodayTasksSmallView(entry: entry)
        }
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    TodayTasksWidget()
} timeline: {
    TodayTasksEntry(
        date: .now,
        tasks: [
            TaskSnapshot(title: "Task 1", completed: true),
            TaskSnapshot(title: "Task 2", completed: false)
        ],
        completedCount: 1,
        totalCount: 2
    )
}
