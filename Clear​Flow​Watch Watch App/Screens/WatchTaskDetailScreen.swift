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
    
    @State private var selectedImageIndex: Int?
    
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
            
            // MARK: Images
            if task.images.isEmpty == false {
                Section {
                    LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 8) {
                        ForEach(Array(task.images.enumerated()), id: \.offset) { index, data in
                            if let uiImage = UIImage(data: data) {
                                Button {
                                    selectedImageIndex = index
                                } label: {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 60)
                                        .clipShape(.rect(cornerRadius: 6))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } header: {
                    Text("Images")
                        .font(.headline)
                }
            }
            
            // MARK: Documents
            if task.documents.isEmpty == false {
                Section {
                    ForEach(Array(task.documentNames.enumerated()), id: \.offset) { index, name in
                        HStack(spacing: 8) {
                            Image(systemName: "doc.text.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(name)
                                    .font(.caption)
                                    .lineLimit(1)
                                
                                if task.documents.indices.contains(index) {
                                    Text(documentSizeString(for: index))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Documents")
                        .font(.headline)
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
        .sheet(isPresented: Binding(
            get: { selectedImageIndex != nil },
            set: { if !$0 { selectedImageIndex = nil } }
        )) {
            if let index = selectedImageIndex,
               task.images.indices.contains(index),
               let uiImage = UIImage(data: task.images[index]) {
                NavigationStack {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 8))
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Close") {
                                    selectedImageIndex = nil
                                }
                            }
                        }
                }
            }
        }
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
    
    private func documentSizeString(for index: Int) -> String {
        guard task.documents.indices.contains(index) else { return "" }
        let bytes = task.documents[index].count
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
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
