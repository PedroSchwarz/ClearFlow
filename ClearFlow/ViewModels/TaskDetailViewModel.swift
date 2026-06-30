//
//  TaskDetailViewModel.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 09/05/26.
//

import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class TaskDetailViewModel {
    let task: TaskItem
    
    var showTopToggle: Bool = false
    var duplicate: Bool = false
    var duplicateDate: Date
    var showDuplicationConfirmation: Bool = false
    private(set) var isDuplicating: Bool = false
    var showImageCarousel: Bool = false
    var selectedImageIndex: Int = 0
    var previewDocumentURL: URL? = nil
    var showProjectPicker: Bool = false
    var showMoveToCalendarSheet: Bool = false
    var moveToCalendarDate: Date = .now
    
    private let notificationService: NotificationService
    private let calendarService: CalendarService
    
    private var debouceToggleButton: Task<Void, Never>? = nil
    
    init(task: TaskItem, notificationService: NotificationService? = nil, calendarService: CalendarService? = nil) {
        self.task = task
        self.duplicateDate = task.dueDate
        self.notificationService = notificationService ?? NotificationService.shared
        self.calendarService = calendarService ?? CalendarService.shared
    }
    
    // MARK: Computed Properties
    
    var canDuplicate: Bool {
        Calendar.current.isDate(task.dueDate, equalTo: duplicateDate, toGranularity: .minute) == false
    }
    
    // MARK: Document Helpers
    
    func documentSizeString(for index: Int) -> String {
        guard task.documents.indices.contains(index) else { return "" }
        let bytes = task.documents[index].count
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
    
    func previewDocument(at index: Int) {
        guard task.documents.indices.contains(index) else { return }
        let data = task.documents[index]
        let name = task.documentNames.indices.contains(index) ? task.documentNames[index] : "document.pdf"
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? data.write(to: tempURL)
        previewDocumentURL = tempURL
    }
    
    func setShowTopToggle(_ value: Bool) {
        debouceToggleButton?.cancel()
        
        debouceToggleButton = Task {
            try? await Task.sleep(for: .milliseconds(300))
            withAnimation {
                showTopToggle = value
            }
        }
    }
    
    // MARK: Task Actions
    
    func toggleTaskCompleted(context: ModelContext) {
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
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
            if task.addToCalendar {
                Task {
                    try? await calendarService.updateEvent(for: task)
                }
            }
        } catch {
            print("Error while toggling tasks completed status: \(error)")
        }
    }
    
    func duplicateTask(context: ModelContext) {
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
        duplicateTask.addToCalendar = task.addToCalendar
        duplicateTask.eventDuration = task.eventDuration
        
        for item in duplicateChecklist {
            item.task = duplicateTask
            context.insert(item)
        }
        
        context.insert(duplicateTask)
        
        do {
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
            
            Task {
                await notificationService.scheduleTaskReminder(for: duplicateTask)
                if duplicateTask.addToCalendar {
                    if let eventId = try? await calendarService.createEvent(for: duplicateTask) {
                        duplicateTask.eventIdentifier = eventId
                        try? context.save()
                    }
                }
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
    
    // MARK: Duplicate State Changes
    
    func handleDuplicateChange(_ newValue: Bool) {
        if showDuplicationConfirmation && newValue {
            showDuplicationConfirmation = false
        }
        
        if newValue == false {
            duplicateDate = task.dueDate
        }
    }
    
    // MARK: Checklist Actions
    
    func toggleChecklistItemCompleted(checklistItem: Checklist, context: ModelContext) {
        withAnimation {
            let index = task.notNullChecklist.firstIndex(of: checklistItem)
            if let index = index {
                task.notNullChecklist[index].completed.toggle()
            }
        }
        
        do {
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while toggling checklist item: \(error)")
        }
    }
    
    func reorderChecklistItems(from source: IndexSet, to destination: Int, context: ModelContext) {
        var sorted = task.notNullChecklist.sorted(by: { $0.order < $1.order })
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, item) in sorted.enumerated() {
            item.order = index + 1
        }
        
        withAnimation {
            task.checklistItems = sorted
        }
        
        do {
            try context.save()
        } catch {
            print("Error while reodering checklist items from \(source) to \(destination): \(error)")
        }
    }
    
    func deleteChecklistItems(at offsets: IndexSet, context: ModelContext) {
        withAnimation {
            for index in offsets {
                let checklist = task.notNullChecklist.sorted(by: { $0.order < $1.order })[index]
                task.checklistItems = task.notNullChecklist.filter { $0 != checklist }
                context.delete(checklist)
            }
        }
        
        do {
            try context.save()
        } catch {
            print("Error while deleting checklist item: \(error)")
        }
    }
    
    // MARK: Project Linking
    
    func moveToProject(_ project: Project, context: ModelContext) {
        notificationService.cancelTaskReminder(for: task)
        
        if task.addToCalendar, task.eventIdentifier != nil {
            Task {
                try? await calendarService.deleteEvent(for: task)
            }
        }
        
        withAnimation {
            task.notify = false
            task.addToCalendar = false
            task.eventIdentifier = nil
            task.eventDuration = 1
            task.project = project
            task.order = (project.notNullTasks.map(\.order).max() ?? 0) + 1
        }
        
        do {
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while moving task to project: \(error)")
        }
        
        showProjectPicker = false
    }
    
    func moveToCalendar(context: ModelContext) {
        withAnimation {
            task.project = nil
            task.order = 0
            task.dueDate = moveToCalendarDate
            task.dependsOn = []
        }
        
        do {
            try context.save()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("Error while moving task to calendar: \(error)")
        }
        
        showMoveToCalendarSheet = false
    }
    
    func prepareMoveToCalendar() {
        moveToCalendarDate = .now
        showMoveToCalendarSheet = true
    }
}
