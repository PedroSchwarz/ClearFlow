//
//  WatchTaskDetailViewModel.swift
//  ClearFlowWatch Watch App
//

import SwiftUI
import SwiftData
import WidgetKit

@MainActor
@Observable
final class WatchTaskDetailViewModel {
    let task: TaskItem
    
    var selectedImageIndex: Int?
    var showImageSheet: Bool = false
    
    private let notificationService: NotificationService
    
    init(task: TaskItem, notificationService: NotificationService? = nil) {
        self.task = task
        self.notificationService = notificationService ?? NotificationService.shared
    }
    
    // MARK: Image Actions
    
    func selectImage(at index: Int) {
        selectedImageIndex = index
        showImageSheet = true
    }
    
    func dismissImageSheet() {
        showImageSheet = false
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
        } catch {
            print("Error toggling task completion: \(error)")
        }
    }
    
    // MARK: Checklist Actions
    
    func toggleChecklistItem(_ item: Checklist, context: ModelContext) {
        withAnimation {
            item.completed.toggle()
            item.completedAt = item.completed ? .now : nil
        }
        
        do {
            try context.save()
        } catch {
            print("Error toggling checklist item: \(error)")
        }
    }
}
