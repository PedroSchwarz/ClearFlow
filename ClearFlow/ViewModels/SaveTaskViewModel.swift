//
//  SaveTaskViewModel.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 09/05/26.
//

import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class SaveTaskViewModel {
    var title: String = ""
    var dueDate: Date = .now
    var notify: Bool = false
    var addToCalendar: Bool = false
    var eventDuration: Double = 1
    var notes: AttributedString = AttributedString()
    var tags: [Tag] = []
    var images: [Data] = []
    var documents: [Data] = []
    var documentNames: [String] = []
    var color: Color = .black
    var checklist: [Checklist] = []
    var editingChecklistItem: Checklist? = nil
    var checklistTitle: String = ""
    var drawingData: Data? = nil
    var audioRecording: Data? = nil
    var audioDuration: Double = 0
    var dependsOn: [TaskItem] = []
    var showDependenciesPicker: Bool = false
    var showDrawingCanvas: Bool = false
    var showDocumentPicker: Bool = false
    var showTagsSheet: Bool = false
    private(set) var isSaving: Bool = false
    var isGeneratingChecklist: Bool = false
    var showAttachmentsAtTop: Bool = false
    
    let task: TaskItem?
    let project: Project?
    
    private let notificationService: NotificationService
    private let calendarService: CalendarService
    
    init(task: TaskItem?, project: Project? = nil, notificationService: NotificationService? = nil, calendarService: CalendarService? = nil) {
        self.task = task
        self.project = task?.project ?? project
        self.notificationService = notificationService ?? NotificationService.shared
        self.calendarService = calendarService ?? CalendarService.shared
        
        if let item = task {
            title = item.title
            dueDate = item.dueDate
            notes = item.attributedNotes
            tags = item.notNullTags
            notify = item.notify
            addToCalendar = item.addToCalendar
            eventDuration = item.eventDuration
            images = item.images
            documents = item.documents
            documentNames = item.documentNames
            color = item.color
            drawingData = item.drawingData
            audioRecording = item.audioRecording
            audioDuration = item.audioDuration
            checklist = item.notNullChecklist.sorted(by: { $0.order < $1.order })
            dependsOn = item.notNullDependsOn
        }
    }
    
    var isInProjectMode: Bool { project != nil }
    
    var sortedDependencies: [TaskItem] {
        dependsOn.sorted(by: { $0.order < $1.order })
    }
    
    func toggleDependency(_ task: TaskItem) {
        if let index = dependsOn.firstIndex(where: { $0.id == task.id }) {
            dependsOn.remove(at: index)
        } else {
            dependsOn.append(task)
        }
    }
    
    func removeDependency(_ task: TaskItem) {
        withAnimation {
            dependsOn.removeAll(where: { $0.id == task.id })
        }
    }
    
    // MARK: Computed Properties
    
    var sortedChecklist: [Checklist] {
        checklist.sorted(by: { $0.order < $1.order })
    }
    
    var hasChecklistItems: Bool {
        checklist.isEmpty == false
    }
    
    var completedChecklistItems: Float {
        Float(checklist.filter(\.completed).count)
    }
    
    var totalChecklistItems: Float {
        Float(checklist.count)
    }
    
    var plainNotes: String {
        String(notes.characters[...])
    }
    
    var isFormValid: Bool {
        title.isEmpty == false && isSaving == false
    }
    
    var isEditing: Bool {
        task != nil
    }
    
    func hasReachedChecklistLimit(isPremium: Bool) -> Bool {
        editingChecklistItem == nil && isPremium == false && checklist.count >= 5
    }
    
    var canNotify: Bool {
        dueDate.timeIntervalSince(.now) >= 5 * 60
    }
    
    // MARK: Document Helpers
    
    func documentSizeString(for index: Int) -> String {
        guard documents.indices.contains(index) else { return "" }
        let bytes = documents[index].count
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
    
    func handleImportedDocuments(_ result: Result<[URL], Error>) {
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
    
    func removeDocument(at index: Int) {
        guard documents.indices.contains(index) else { return }
        withAnimation {
            documents.remove(at: index)
            documentNames.remove(at: index)
        }
    }
    
    // MARK: Image Actions
    
    func removeImage(at index: Int) {
        guard images.indices.contains(index) else { return }
        withAnimation {
            _ = images.remove(at: index)
        }
    }
    
    // MARK: Drawing Actions
    
    func clearDrawing() {
        withAnimation {
            drawingData = nil
        }
    }
    
    // MARK: Audio Actions
    
    func setAudioRecording(_ data: Data, duration: Double) {
        withAnimation {
            audioRecording = data
            audioDuration = duration
        }
    }
    
    func clearAudioRecording() {
        withAnimation {
            audioRecording = nil
            audioDuration = 0
        }
    }
    
    // MARK: Checklist Actions
    
    func insertChecklistItem() {
        withAnimation {
            checklist.append(.init(title: checklistTitle, order: checklist.count + 1))
            checklistTitle = ""
        }
    }
    
    func updateChecklistItem() {
        withAnimation {
            guard let editingItem = editingChecklistItem else { return }
            
            let index = checklist.firstIndex(of: editingItem)
            if let index = index {
                checklist[index].title = checklistTitle
                editingChecklistItem = nil
                checklistTitle = ""
            }
        }
    }
    
    func toggleChecklistItemCompleted(checklistItem: Checklist) {
        withAnimation {
            let index = checklist.firstIndex(of: checklistItem)
            if let index = index {
                checklist[index].completed.toggle()
            }
        }
    }
    
    func reorderChecklistItems(from source: IndexSet, to destination: Int) {
        var sorted = checklist.sorted(by: { $0.order < $1.order })
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, item) in sorted.enumerated() {
            item.order = index + 1
        }
        
        withAnimation {
            checklist = sorted
        }
    }
    
    func deleteChecklistItems(at offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                checklist = checklist.sorted(by: { $0.order < $1.order }).filter { $0 != checklist[index] }
            }
        }
    }
    
    func selectChecklistItem(_ item: Checklist) {
        withAnimation {
            if editingChecklistItem?.id == item.id {
                editingChecklistItem = nil
                checklistTitle = ""
            } else {
                editingChecklistItem = item
                checklistTitle = item.title
            }
        }
    }
    
    func handleDueDateChange() {
        if notify && canNotify == false {
            notify = false
        }
    }
    
    func applyDefaultColor(for colorScheme: ColorScheme) {
        guard task == nil else { return }
        color = colorScheme == .dark ? .white : .black
    }
    
    // MARK: AI Checklist Generation
    
    private let aiChecklistService = AIChecklistService.shared
    
    func generateChecklist(isPremium: Bool) {
        isGeneratingChecklist = true
        
        Task {
            defer { isGeneratingChecklist = false }
            
            do {
                let items = try await aiChecklistService.generateChecklist(title: title, notes: plainNotes)
                let maxItems = isPremium ? items.count : 5
                let itemsToUse = Array(items.prefix(maxItems))
                
                withAnimation(.bouncy) {
                    checklist = itemsToUse.enumerated().map { index, item in
                        Checklist(title: item.title, order: index + 1)
                    }
                    editingChecklistItem = nil
                    checklistTitle = ""
                }
            } catch {
                print("Failed to generate checklist: \(error)")
            }
        }
    }
    
    // MARK: Save Actions
    
    func save(context: ModelContext, dismiss: DismissAction) {
        if isEditing {
            updateTask(context: context, dismiss: dismiss)
        } else {
            createTask(context: context, dismiss: dismiss)
        }
    }
    
    private func createTask(context: ModelContext, dismiss: DismissAction) {
        isSaving = true
        
        let effectiveNotify = isInProjectMode ? false : notify
        let effectiveAddToCalendar = isInProjectMode ? false : addToCalendar
        
        let taskItem = TaskItem(
            title: title,
            notes: plainNotes,
            dueDate: dueDate,
            notify: effectiveNotify,
            images: images,
            documents: documents,
            documentNames: documentNames,
            color: color,
            checklist: checklist,
            tags: tags
        )
        taskItem.attributedNotes = notes
        taskItem.drawingData = drawingData
        taskItem.audioRecording = audioRecording
        taskItem.audioDuration = audioDuration
        taskItem.addToCalendar = effectiveAddToCalendar
        taskItem.eventDuration = eventDuration
        
        if let project {
            taskItem.project = project
            taskItem.order = (project.notNullTasks.map(\.order).max() ?? 0) + 1
            taskItem.dependsOn = dependsOn
        }
        
        context.insert(taskItem)
        
        for item in checklist {
            item.task = taskItem
            context.insert(item)
        }
        
        do {
            try context.save()
            
            if isInProjectMode == false {
                Task {
                    await notificationService.scheduleTaskReminder(for: taskItem)
                    if taskItem.addToCalendar {
                        if let eventId = try? await calendarService.createEvent(for: taskItem) {
                            taskItem.eventIdentifier = eventId
                            try? context.save()
                        }
                    }
                }
            }
            
            WidgetCenter.shared.reloadAllTimelines()
            
            isSaving = false
            
            dismiss()
        } catch {
            print("Unable to create new task: \(error)")
            
            isSaving = false
        }
    }
    
    private func updateTask(context: ModelContext, dismiss: DismissAction) {
        guard let task = task else { return }
        
        isSaving = true
        
        task.title = title
        task.attributedNotes = notes
        task.dueDate = dueDate
        task.notify = isInProjectMode ? false : notify
        task.addToCalendar = isInProjectMode ? false : addToCalendar
        task.eventDuration = eventDuration
        task.images = images
        task.documents = documents
        task.documentNames = documentNames
        task.drawingData = drawingData
        task.audioRecording = audioRecording
        task.audioDuration = audioDuration
        task.color = color
        task.tags = tags
        if isInProjectMode {
            task.dependsOn = dependsOn
        }
        
        let oldItems = task.checklistItems ?? []
        let newItems = checklist
        
        let deletedItems = oldItems.filter { old in
            !newItems.contains(where: { $0.id == old.id })
        }
        
        for item in deletedItems {
            context.delete(item)
        }
        
        let insertedItems = newItems.filter { new in
            !oldItems.contains(where: { $0.id == new.id })
        }
        
        for item in insertedItems {
            item.task = task
            context.insert(item)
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
            try context.save()
            
            if isInProjectMode == false {
                Task {
                    notificationService.cancelTaskReminder(for: task)
                    await notificationService.scheduleTaskReminder(for: task)
                    if task.addToCalendar {
                        if task.eventIdentifier != nil {
                            try? await calendarService.updateEvent(for: task)
                        } else {
                            if let eventId = try? await calendarService.createEvent(for: task) {
                                task.eventIdentifier = eventId
                                try? context.save()
                            }
                        }
                    } else if task.eventIdentifier != nil {
                        try? await calendarService.deleteEvent(for: task)
                        task.eventIdentifier = nil
                        task.eventDuration = 1
                        try? context.save()
                    }
                }
            }
            
            WidgetCenter.shared.reloadAllTimelines()
            isSaving = false
            
            dismiss()
        } catch {
            print("Unable to update task: \(error)")
            
            isSaving = false
        }
    }
}
