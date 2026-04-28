//
//  TaskDetailsScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 02/04/26.
//

import SwiftUI
import SwiftData
import QuickLook

struct TaskScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    @State private var isDuplicating: Bool = false
    @State private var duplicate: Bool = false
    @State private var duplicateDate: Date = .now
    @State private var showDuplicationConfirmation: Bool = false
    @State private var showImageCarousel = false
    @State private var selectedImageIndex = 0
    @State private var previewDocumentURL: URL? = nil
    
    private var canDuplicate: Bool {
        Calendar.current.isDate(task.dueDate, equalTo: duplicateDate, toGranularity: .minute) == false
    }
    
    let task: TaskItem
    let onEdit: () -> Void
    
    init(task: TaskItem, onEdit: @escaping () -> Void) {
        self.task = task
        self.onEdit = onEdit
        
        _duplicateDate = .init(initialValue: task.dueDate)
    }
    
    var body: some View {
        ScreenBackground {
            List {
                Text(task.title)
                    .font(.largeTitle.bold())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.top, .zero)
                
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
                        .shadow(radius: 2)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top) {
                        Text(task.isOverdue ? "Is Overdue" : task.completed ? "Completed" : "In Progress")
                            .font(.headline)
                            .foregroundStyle(task.isOverdue ? .red : task.completed ? .green : .accentColor)
                        
                        Spacer()
                        
                        Text("Due time:")
                            .font(.callout)
                        
                        Text(task.dueDate, format: .dateTime.hour().minute())
                            .font(.callout)
                            .bold()
                            .if(task.isOverdue) {
                                $0
                                    .foregroundStyle(.red)
                            }
                    }
                        
                    if task.completed, let completedAt = task.completedAt {
                        HStack(spacing: 4) {
                            Text("Completed at")
                            
                            if subscriptionService.isPremium {
                                Text(completedAt, format: .dateTime.day().month().hour().minute())
                                    .bold()
                            } else {
                                Text(completedAt, format: .dateTime.hour().minute())
                                    .bold()
                            }
                        }
                        .font(.callout)
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.title2.weight(.semibold))
                    
                    Group {
                        if task.notes.isEmpty {
                            Text("No notes provided")
                                .font(.headline.weight(.regular))
                        } else {
                            Text(task.notes)
                                .font(.headline.weight(.regular))
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.systemGray6), in: .rect(cornerRadius: 16))
                    
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Toggle(isOn: $duplicate) {
                                Label {
                                    Text("Duplicate Task")
                                } icon: {
                                    Image(systemName: duplicate ? "document.on.document.fill" : "document.on.document")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 16, height: 16)
                                        .contentTransition(.symbolEffect(.replace))
                                }
                                .foregroundStyle(Color.accentColor)
                            }
                            .toggleStyle(.button)
                            .disabled(subscriptionService.isPremium == false)
                            .opacity(subscriptionService.isPremium == false ? 0.5 : 1)
                            .animation(.none, value: duplicate)
                            
                            Spacer(minLength: 32)
                            
                            if showDuplicationConfirmation {
                                Image(systemName: "checkmark.circle")
                                    .foregroundStyle(.green)
                                    .transition(.opacity)
                            }
                        }
                        
                        if duplicate {
                            DatePicker("For date", selection: $duplicateDate)
                                .font(.body)
                                .datePickerStyle(.compact)
                                .transition(.blurReplace)
                            
                            Button {
                                duplicateTask()
                            } label: {
                                Text("Duplicate")
                                    .frame(maxWidth: .infinity)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.glass)
                            .tint(.green)
                            .disabled(canDuplicate == false)
                            .transition(.blurReplace)
                        }
                    }
                    .animation(.smooth, value: duplicate)
                    .disabled(isDuplicating)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                if task.images.isEmpty == false {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Images")
                            .font(.title2)
                        
                        LazyVGrid(columns: .init(repeating: .init(.flexible(), spacing: 16), count: 2), spacing: 16) {
                            ForEach(Array(task.images.enumerated()), id: \.offset) { index, data in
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
                
                if task.documents.isEmpty == false {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Documents")
                            .font(.title2)
                        
                        ForEach(Array(task.documentNames.enumerated()), id: \.offset) { index, name in
                            Button {
                                previewDocument(at: index)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "doc.text.fill")
                                        .font(.title2)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 32)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(name)
                                            .font(.callout.weight(.medium))
                                            .lineLimit(1)
                                        
                                        Text(documentSizeString(for: index))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    Spacer()
                                }
                                .padding(12)
                                .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .disabled(subscriptionService.isPremium == false)
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                if task.notNullChecklist.isEmpty == false {
                    VStack(alignment: .leading) {
                        Text("Checklist")
                            .font(.title2)
                        
                        ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                            .tint(.green)
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    ForEach(task.notNullChecklist.sorted(by: { $0.order < $1.order })) { checklist in
                        HStack(alignment: .center, spacing: 16) {
                            Image(systemName: checklist.completed ? "circle.fill" : "circle")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 12)
                                .contentTransition(.symbolEffect(.replace))
                                .foregroundStyle(checklist.completed ? .green : .primary)
                            
                            Text(checklist.title)
                                .strikethrough(checklist.completed)
                            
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
        .onChange(of: duplicate, { _, newValue in
            if showDuplicationConfirmation && newValue {
                showDuplicationConfirmation = false
            }
            
            if newValue == false {
                duplicateDate = task.dueDate
            }
        })
        .fullScreenCover(isPresented: $showImageCarousel) {
            FullScreenImageCarousel(
                images: task.images,
                selectedIndex: $selectedImageIndex
            )
        }
        .quickLookPreview($previewDocumentURL)
        .toolbar {
            ToolbarItem {
                Button {
                    onEdit()
                } label: {
                    Image(systemName: "pencil")
                }
            }
            
            if subscriptionService.isPremium {
                ToolbarItem(placement: .principal) {
                    Text(task.dueDate, format: .dateTime.day().month().year())
                }
            }
        }
    }
    
    // MARK: Document size helper
    
    private func documentSizeString(for index: Int) -> String {
        guard task.documents.indices.contains(index) else { return "" }
        let bytes = task.documents[index].count
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
    
    // MARK: Preview document
    
    private func previewDocument(at index: Int) {
        guard task.documents.indices.contains(index) else { return }
        let data = task.documents[index]
        let name = task.documentNames.indices.contains(index) ? task.documentNames[index] : "document.pdf"
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? data.write(to: tempURL)
        previewDocumentURL = tempURL
    }
    
    // MARK: Duplicate task
    
    private func duplicateTask() {
        isDuplicating = true
        
        var duplicateChecklist: [Checklist] = []
        
        for checklistItem in task.notNullChecklist {
            duplicateChecklist.append(.init(title: checklistItem.title, order: checklistItem.order))
        }
        
        let duplicateTask = TaskItem(
            title: task.title,
            notes: task.notes,
            dueDate: duplicateDate,
            notify: task.notify,
            images: task.images,
            documents: task.documents,
            documentNames: task.documentNames,
            color: task.color,
            checklist: duplicateChecklist
        )
        
        for item in duplicateChecklist {
            item.task = duplicateTask
            modelContext.insert(item)
        }
        
        modelContext.insert(duplicateTask)
        
        do {
            try modelContext.save()
            
            Task {
                await NotificationService.shared.scheduleTaskReminder(for: duplicateTask)
            }
            
            duplicate = false
            duplicateDate = task.dueDate
            showDuplicationConfirmation = true
            
            isDuplicating = false
        } catch {
            print("Unable to duplicate task: \(error)")
            
            isDuplicating = false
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
            let index = task.notNullChecklist.firstIndex(of: checklistItem)
            if let index = index {
                self.task.notNullChecklist[index].completed.toggle()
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
        var sorted = task.notNullChecklist.sorted(by: { $0.order < $1.order })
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
                let checklist = task.notNullChecklist.sorted(by: { $0.order < $1.order })[index]
                task.checklistItems = task.notNullChecklist.filter { $0 != checklist }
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
