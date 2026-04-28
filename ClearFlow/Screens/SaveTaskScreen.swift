//
//  SaveTaskScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SaveTaskScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    @State private var isSaving: Bool = false
    @State private var title: String = ""
    @State private var dueDate: Date = .now
    @State private var notify: Bool = false
    @State private var notes: String = ""
    @State private var images: [Data] = []
    @State private var documents: [Data] = []
    @State private var documentNames: [String] = []
    @State private var showDocumentPicker: Bool = false
    @State private var color: Color = .white
    @State private var checklistItem: Checklist? = nil
    @State private var checklistTitle: String = ""
    @State private var checklist: [Checklist] = []
    
    @FocusState private var focused: Bool
    
    let task: TaskItem?
    
    private var hasChecklistItems: Bool {
        checklist.isEmpty == false
    }
    
    private var completedChecklistItems: Float {
        Float(checklist.filter(\.completed).count)
    }
    
    private var totalChecklistItems: Float {
        Float(checklist.count)
    }
    
    private var isFormValid: Bool {
        title.isEmpty == false && isSaving == false
    }
    
    private var isEditing: Bool {
        task != nil
    }
    
    private var hasReachedChecklistLimit: Bool {
        checklistItem == nil && subscriptionService.isPremium == false && checklist.count >= 5
    }
    
    private var canNotify: Bool {
        dueDate.timeIntervalSince(.now) >= 5 * 60
    }
    
    init(task: TaskItem? = nil) {
        self.task = task
        
        if let item = task {
            _title = .init(initialValue: item.title)
            _dueDate = .init(initialValue: item.dueDate)
            _notes = .init(initialValue: item.notes)
            _notify = .init(initialValue: item.notify)
            _images = .init(initialValue: item.images)
            _documents = .init(initialValue: item.documents)
            _documentNames = .init(initialValue: item.documentNames)
            _color = .init(initialValue: item.color)
            _checklist = .init(initialValue: item.notNullChecklist.sorted(by: { $0.order < $1.order }))
        }
    }
    
    var body: some View {
        ScreenBackground {
            ScrollViewReader { proxy in
                List {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Title")
                                .font(.title2)
                            
                            ColorPicker("", selection: $color)
                        }
                        
                        TextField("Something Important", text: $title)
                            .focused($focused)
                            .textInputAutocapitalization(.words)
                            .font(.body)
                            .padding()
                            .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                        
                        if subscriptionService.isPremium {
                            DatePicker("Due Date", selection: $dueDate)
                                .font(.body)
                                .datePickerStyle(.compact)
                        } else {
                            DatePicker("Due Time", selection: $dueDate, displayedComponents: .hourAndMinute)
                                .font(.body)
                                .datePickerStyle(.compact)
                        }
                    }
                    .padding(.top)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    VStack(alignment: .leading) {
                        Text("Notes")
                            .font(.title2)
                        
                        TextField("Anything relevant for the task", text: $notes, axis: .vertical)
                            .focused($focused)
                            .lineLimit(5...10)
                            .multilineTextAlignment(.leading)
                            .textInputAutocapitalization(.sentences)
                            .font(.body)
                            .padding()
                            .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                        
                        Toggle(isOn: $notify) {
                            Label {
                                Text("Notify Me")
                            } icon: {
                                Image(systemName: notify ? "bell.fill" : "bell")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 16, height: 16)
                                    .contentTransition(.symbolEffect(.replace))
                            }
                            .foregroundStyle(Color.accentColor)
                        }
                        .toggleStyle(.button)
                        .disabled(canNotify == false)
                        .opacity(canNotify == false ? 0.5 : 1)
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    imagesSection
                    
                    documentsSection
                    
                    VStack(alignment: .leading) {
                        HStack(alignment: .bottom) {
                            Text("Checklist")
                                .font(.title2)
                            
                            if subscriptionService.isPremium == false {
                                Text("**\(checklist.count)**/5")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .monospaced()
                            }
                        }
                        
                        HStack(alignment: .center, spacing: 8) {
                            TextField("A helpful step for the task", text: $checklistTitle)
                                .focused($focused)
                                .font(.body)
                                .padding(16)
                                .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                            
                            Button {
                                if checklistItem != nil {
                                    updateChecklistItem()
                                } else {
                                    insertChecklistItem()
                                }
                            } label: {
                                Image(systemName: "checkmark")
                            }
                            .buttonBorderShape(.circle)
                            .buttonStyle(.glass)
                            .controlSize(.large)
                            .tint(.green)
                            .disabled(checklistTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .disabled(hasReachedChecklistLimit)
                        
                        if checklist.isEmpty == false {
                            ProgressView(value: completedChecklistItems, total: totalChecklistItems)
                                .animation(.snappy, value: completedChecklistItems)
                                .tint(.green)
                                .padding([.trailing, .top], 8)
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .id("checklist-input")
                    
                    ForEach(checklist.sorted(by: { $0.order < $1.order })) { item in
                        Button {
                            withAnimation {
                                if checklistItem?.id == item.id {
                                    checklistItem = nil
                                    checklistTitle = ""
                                } else {
                                    checklistItem = item
                                    checklistTitle = item.title
                                    proxy.scrollTo("checklist-input", anchor: .top)
                                }
                            }
                        } label: {
                            HStack(alignment: .center, spacing: 16) {
                                Image(systemName: item.completed ? "circle.fill" : "circle")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 12)
                                    .contentTransition(.symbolEffect(.replace))
                                    .foregroundStyle(item.completed ? .green : .primary)
                                
                                Text(item.title)
                                    .strikethrough(item.completed)
                                
                                Spacer()
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    toggleChecklistItemCompleted(checklistItem: item)
                                } label: {
                                    Image(systemName: item.completed ? "xmark" : "checkmark")
                                }
                                .tint(item.completed ? .orange : .green)
                            }
                            .contentShape(.rect)
                            .scaleEffect(checklistItem?.id == item.id ? 0.9 : 1.0)
                        }
                        .buttonStyle(.plain)
                    }
                    .onMove(perform: reorderChecklistItem(from:to:))
                    .onDelete(perform: deleteChecklistItem(for:))
                    .listRowBackground(Color.clear)
                    
                    Button {
                        if isEditing {
                            updateTask()
                        } else {
                            createTask()
                        }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Save Task")
                                .frame(maxWidth: .infinity, alignment: .center)
                                .contentShape(.rect)
                        }
                    }
                    .buttonStyle(.glass)
                    .tint(.green)
                    .disabled(isFormValid == false)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .padding(.top)
                }
                .listStyle(.plain)
                .scrollIndicators(.hidden)}
        }
        .onChange(of: dueDate, { _, newValue in
            if notify && canNotify == false {
                notify = false
            }
        })
        .fileImporter(
            isPresented: $showDocumentPicker,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                for url in urls {
                    guard url.startAccessingSecurityScopedResource() else { continue }
                    defer { url.stopAccessingSecurityScopedResource() }
                    
                    if let data = try? Data(contentsOf: url) {
                        documents.append(data)
                        documentNames.append(url.lastPathComponent)
                    }
                }
            case .failure:
                break
            }
        }
        .toolbar {
            ToolbarItem(placement: .keyboard) {
                HStack {
                    Spacer()
                    
                    Button {
                        focused = false
                    } label: {
                        Text("Done")
                    }
                }
            }
        }
        .navigationTitle(isEditing ? "Update Task" : "Create Task")
        .disabled(isSaving)
    }
    
    // MARK: Images section
    
    private var imagesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Images")
                .font(.title2)
            
            if subscriptionService.isPremium == false {
                NavigationLink(value: Route.settings) {
                    Text("Unlock with Premium access")
                        .foregroundStyle(.secondary)
                }
            } else {
                MultiImagePicker(images: images) { images = $0 }
                
                imageGrid
            }
        }
        .animation(.snappy, value: images.count)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
    
    @ViewBuilder
    private var imageGrid: some View {
        if images.isEmpty == false {
            let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
            
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, data in
                    imageGridItem(index: index, data: data)
                }
            }
        }
    }
    
    private func imageGridItem(index: Int, data: Data) -> some View {
        ZStack(alignment: .topTrailing) {
            ImagePreview(data: data, maxHeight: 100)
            
            Button {
                removeImage(at: index)
            } label: {
                Image(systemName: "xmark.circle")
                    .font(.title3)
                    .foregroundStyle(.red)
                    .background(Circle().fill(Color(.systemGray6)).padding(3))
                    .shadow(radius: 2)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .offset(x: 6, y: -6)
        }
    }
    
    private func removeImage(at index: Int) {
        guard images.indices.contains(index) else { return }
        withAnimation {
            _ = images.remove(at: index)
        }
    }
    
    // MARK: Documents section
    
    private var documentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Documents")
                .font(.title2)
            
            if subscriptionService.isPremium == false {
                NavigationLink(value: Route.settings) {
                    Text("Unlock with Premium access")
                        .foregroundStyle(.secondary)
                }
            } else {
                Button {
                    showDocumentPicker = true
                } label: {
                    Text("Select Documents")
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                }
                .buttonStyle(.glass)
                
                ForEach(Array(documentNames.enumerated()), id: \.offset) { index, name in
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
                        
                        Button {
                            guard documents.indices.contains(index) else { return }
                            withAnimation {
                                documents.remove(at: index)
                                documentNames.remove(at: index)
                            }
                        } label: {
                            Image(systemName: "xmark.circle")
                                .font(.body)
                                .foregroundStyle(.red)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                }
            }
        }
        .animation(.snappy, value: documentNames.count)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
    
    // MARK: Document size helper
    
    private func documentSizeString(for index: Int) -> String {
        guard documents.indices.contains(index) else { return "" }
        let bytes = documents[index].count
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
    
    // MARK: Insert checklist item
    
    private func insertChecklistItem() {
        withAnimation {
            checklist.append(.init(title: checklistTitle, order: checklist.count + 1))
            checklistTitle = ""
        }
    }
    
    // MARK: Update checklist item
    
    private func updateChecklistItem() {
        withAnimation {
            guard let checklistItem = checklistItem else { return }
            
            let index = checklist.firstIndex(of: checklistItem)
            if let index = index {
                self.checklist[index].title = checklistTitle
                self.checklistItem = nil
                self.checklistTitle = ""
            }
        }
    }
    
    // MARK: Toogle checklist item
    
    private func toggleChecklistItemCompleted(checklistItem: Checklist) {
        withAnimation {
            let index = checklist.firstIndex(of: checklistItem)
            if let index = index {
                self.checklist[index].completed.toggle()
            }
        }
    }
    
    // MARK: Reorder checklist item
    
    private func reorderChecklistItem(from source: IndexSet, to destination: Int) {
        var sorted = checklist.sorted(by: { $0.order < $1.order })
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, item) in sorted.enumerated() {
            item.order = index + 1
        }
        
        withAnimation {
            checklist = sorted
        }
    }
    
    // MARK: Delete checklist item
    
    private func deleteChecklistItem(for offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                checklist = checklist.sorted(by: { $0.order < $1.order }).filter { $0 != checklist[index] }
            }
        }
    }
    
    // MARK: Create TaskItem and Checklist items
    
    private func createTask() {
        isSaving = true
        
        let taskItem = TaskItem(
            title: title,
            notes: notes,
            dueDate: dueDate,
            notify: notify,
            images: images,
            documents: documents,
            documentNames: documentNames,
            color: color,
            checklist: checklist
        )
        
        for item in checklist {
            item.task = taskItem
            modelContext.insert(item)
        }
        
        modelContext.insert(taskItem)
        
        do {
            try modelContext.save()
            
            Task {
                await NotificationService.shared.scheduleTaskReminder(for: taskItem)
            }
            
            isSaving = false
            
            dismiss()
        } catch {
            print("Unable to create new task: \(error)")
            
            isSaving = false
        }
    }
    
    // MARK: Update Task and Checklist items
    
    private func updateTask() {
        isSaving = true
        
        guard let task = task else { return }
        
        task.title = title
        task.notes = notes
        task.dueDate = dueDate
        task.notify = notify
        task.images = images
        task.documents = documents
        task.documentNames = documentNames
        task.color = color
        
        let oldItems = task.checklistItems ?? []
        let newItems = checklist
        
        let deletedItems = oldItems.filter { old in
            !newItems.contains(where: { $0.id == old.id })
        }
        
        for item in deletedItems {
            modelContext.delete(item)
        }
        
        let insertedItems = newItems.filter { new in
            !oldItems.contains(where: { $0.id == new.id })
        }
        
        for item in insertedItems {
            item.task = task
            modelContext.insert(item)
        }
        
        for item in newItems {
            if let existing = oldItems.first(where: { $0.id == item.id }) {
                existing.title = item.title
                existing.completed = item.completed
                existing.order = item.order
            }
        }
        
        task.checklistItems = newItems
        
        do {
            try modelContext.save()
            
            Task {
                NotificationService.shared.cancelTaskReminder(for: task)
                await NotificationService.shared.scheduleTaskReminder(for: task)
            }
            
            isSaving = false
            
            dismiss()
        } catch {
            print("Unable to update task: \(error)")
            
            isSaving = false
        }
    }
}

#Preview {
    SaveTaskScreen()
}
