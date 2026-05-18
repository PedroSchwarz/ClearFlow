//
//  WatchTaskDetailScreen.swift
//  ClearFlowWatch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import SwiftUI
import SwiftData
import WidgetKit

struct WatchTaskDetailScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    let task: TaskItem
    
    private let notificationService: NotificationService = .shared
    
    var body: some View {
        List {
            // MARK: Title & Color
            HStack(alignment: .top) {
                Text(task.title)
                    .font(.title3)
                
                Spacer(minLength: 4)
                
                Image(systemName: "circle.fill")
                    .foregroundStyle(task.color)
                    .shadow(radius: 2)
            }
            
            // MARK: Status & Due Time
            VStack(alignment: .leading, spacing: 6) {
                Text(task.isOverdue ? "Overdue" : task.completed ? "Completed" : "In Progress")
                    .font(.subheadline.bold())
                    .foregroundStyle(task.isOverdue ? .red : task.completed ? .green : .accentColor)
                
                Text(task.dueDate, format: .dateTime.day().month().year())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundStyle(task.isOverdue ? .red : .primary)
                    
                    Text(task.dueDate, format: .dateTime.hour().minute())
                        .font(.caption.bold())
                        .foregroundStyle(task.isOverdue ? .red : .primary)
                }
                
                if task.completed, let completedAt = task.completedAt {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle")
                            .font(.caption)
                            .foregroundStyle(.green)
                        
                        Text("Completed at")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(completedAt, format: .dateTime.hour().minute())
                            .font(.caption.bold())
                    }
                }
            }
            .listRowBackground(Color.clear)
            
            // MARK: Notification
            if task.notify {
                HStack(spacing: 6) {
                    Image(systemName: "bell.fill")
                    Text("Reminder enabled")
                        .font(.caption)
                }
                .foregroundStyle(.blue)
            }
            
            // MARK: Notes
            if task.notes.isEmpty == false {
                Section {
                    Text(task.notes)
                        .font(.subheadline)
                } header: {
                    Text("Notes")
                }
            }
            
            // MARK: Checklist
            if task.hasChecklistItems {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(
                            value: task.completedChecklistItems,
                            total: task.totalChecklistItems
                        )
                        .tint(.green)
                        
                        Text("\(Int(task.completedChecklistItems)) of \(Int(task.totalChecklistItems)) completed")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    let sortedChecklist = task.notNullChecklist.sorted { $0.order < $1.order }
                    
                    ForEach(sortedChecklist) { item in
                        HStack(spacing: 8) {
                            Image(systemName: item.completed ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                                .foregroundStyle(item.completed ? .green : .secondary)
                            
                            Text(item.title)
                                .font(.subheadline)
                                .strikethrough(item.completed)
                                .foregroundStyle(item.completed ? .secondary : .primary)
                        }
                        .swipeActions(edge: .leading) {
                            Button(
                                item.completed ? "Mark Incomplete" : "Mark Complete",
                                systemImage: item.completed ? "xmark" : "checkmark"
                            ) {
                                toggleChecklistItem(item)
                            }
                            .tint(item.completed ? .orange : .green)
                        }
                    }
                } header: {
                    Text("Checklist")
                        .font(.headline)
                }
            }
            
            // MARK: Complete / Incomplete Button
            Section {
                Button {
                    toggleCompleteTask()
                } label: {
                    Label {
                        Text(task.completed ? "Mark as Incomplete" : "Mark as Complete")
                    } icon: {
                        Image(systemName: task.completed ? "xmark.circle" : "checkmark.circle")
                            .foregroundStyle(task.completed ? .orange : .green)
                    }
                    .contentTransition(.symbolEffect(.replace))
                }
            }
        }
        .navigationTitle("Details")
    }
    
    // MARK: Actions
    
    private func toggleCompleteTask() {
        withAnimation {
            task.completed.toggle()
            if task.completed {
                task.completedAt = .now
                notificationService.cancelTaskReminder(for: task)
            } else {
                task.completedAt = nil
                Task {
                    await notificationService.scheduleTaskReminder(for: task)
                }
            }
        }
        
        do {
            try modelContext.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error toggling task completion: \(error)")
        }
    }
    
    private func toggleChecklistItem(_ item: Checklist) {
        withAnimation {
            item.completed.toggle()
            item.completedAt = item.completed ? .now : nil
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error toggling checklist item: \(error)")
        }
    }
}
