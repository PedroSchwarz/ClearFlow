//
//  TaskDetailsScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 02/04/26.
//

import SwiftUI
import SwiftData

struct TaskScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    let task: TaskItem
    let onEdit: () -> Void
    
    @State private var showImageCarousel = false
    @State private var selectedImageIndex = 0
    
    var body: some View {
        ScreenBackground {
            List {
                Text(task.title)
                    .font(.largeTitle.bold())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                
                HStack(spacing: 16) {
                    Button {
                        toggleTaskCompleted()
                    } label: {
                        Label {
                            Text(task.completed ? "Mark as Incomplete" : "Mark as Complete")
                        } icon: {
                            Image(systemName: task.completed ? "xmark.circle" : "checkmark.circle")
                                .foregroundStyle(task.completed ? .orange : .green)
                        }
                        .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.glass)
                    
                    Spacer()
                    
                    if task.notify {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(Color.accentColor)
                    }
                    
                    Image(systemName: "circle.fill")
                        .foregroundStyle(task.color)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.completed ? "Completed" : "In Progress")
                            .font(.headline)
                            .foregroundStyle(task.completed ? .green : .accentColor)
                        
                        if task.completed, let completedAt = task.completedAt {
                            HStack(spacing: 4) {
                                Text("Completed at")
                                
                                Text(completedAt, format: .dateTime.hour().minute())
                                    .bold()
                            }
                            .font(.callout)
                        }
                    }
                    
                    Spacer()
                    
                    Text("Due time:")
                        .font(.callout)
                    
                    Text(task.dueDate, format: .dateTime.hour().minute())
                        .font(.callout)
                        .bold()
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.title2)
                    
                    if task.notes.isEmpty {
                        Text("No notes provided")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(task.notes)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                if task.images.isEmpty == false {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Images")
                            .font(.title2)
                        
                        LazyVGrid(columns: .init(repeating: .init(.flexible(), spacing: 16), count: 2), spacing: 16) {
                            ForEach(task.images.indices, id: \.self) { index in
                                let data = task.images[index]
                                
                                Button {
                                    selectedImageIndex = index
                                    showImageCarousel = true
                                } label: {
                                    ImagePreview(data: data, maxHeight: 100)
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .disabled(subscriptionService.isPremium == false)
                            }
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                if task.checklistItems.isEmpty == false {
                    VStack(alignment: .leading) {
                        Text("Checklist")
                            .font(.title2)
                        
                        ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                            .tint(.green)
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    ForEach(task.checklistItems.sorted(by: { $0.order < $1.order })) { checklist in
                        HStack(alignment: .center, spacing: 16) {
                            Image(systemName: checklist.completed ? "circle.fill" : "circle")
                                .contentTransition(.symbolEffect(.replace))
                                .foregroundStyle(checklist.completed ? .green : .primary)
                            
                            Text(checklist.title)
                            
                            Spacer()
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                toggleChecklistItemCompleted(checklistItem: checklist)
                            } label: {
                                Image(systemName: checklist.completed ? "xmark" : "checkmark")
                            }
                            .tint(checklist.completed ? .orange : .green)
                        }
                    }
                    .onMove(perform: reorderChecklistItem(from:to:))
                    .onDelete(perform: deleteChecklistItem(for:))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .scrollIndicators(.hidden)
        }
        .fullScreenCover(isPresented: $showImageCarousel) {
            FullScreenImageCarousel(
                images: task.images,
                selectedIndex: $selectedImageIndex
            )
        }
        .toolbar {
            ToolbarItem {
                Button {
                    onEdit()
                } label: {
                    Image(systemName: "pencil")
                }
            }
        }
    }
    
    // MARK: Toggle task complete status
    
    private func toggleTaskCompleted() {
        withAnimation {
            task.completed.toggle()
            if task.completed {
                task.completedAt = .now
                NotificationService.shared.cancelTaskReminder(for: task)
            } else {
                task.completedAt = nil
                Task {
                    await NotificationService.shared.scheduleTaskReminder(for: task)
                }
            }
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error while toggling tasks completed status: \(error)")
        }
    }
    
    // MARK: Toggle checklist item
    
    private func toggleChecklistItemCompleted(checklistItem: Checklist) {
        withAnimation {
            let index = task.checklistItems.firstIndex(of: checklistItem)
            if let index = index {
                self.task.checklistItems[index].completed.toggle()
            }
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error while toggling checklist item: \(error)")
        }
    }
    
    // MARK: Reorder checklist item
    
    private func reorderChecklistItem(from source: IndexSet, to destination: Int) {
        var sorted = task.checklistItems.sorted(by: { $0.order < $1.order })
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, item) in sorted.enumerated() {
            item.order = index + 1
        }
        
        withAnimation {
            task.checklistItems = sorted
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error while reodering checklist items from \(source) to \(destination): \(error)")
        }
    }
    
    // MARK: Delete checklist item
    
    private func deleteChecklistItem(for offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                let checklist = task.checklistItems.sorted(by: { $0.order < $1.order })[index]
                task.checklistItems = task.checklistItems.filter { $0 != checklist }
                modelContext.delete(checklist)
            }
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error while deleting checklist item: \(error)")
        }
    }
}

#Preview {
    TaskScreen(task: .init(title: "Task 2", notes: "", dueDate: .now, notify: false, images: [], color: Color.app, checklist: [])) { }
}
