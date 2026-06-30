import Foundation
import SwiftData
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

@Model
final class TaskItem: Identifiable {
    var id: UUID = UUID()
    var title: String = ""
    var notes: String = ""
    @Attribute(.externalStorage) var images: [Data] = []
    @Attribute(.externalStorage) var documents: [Data] = []
    var documentNames: [String] = []
    @Attribute(.externalStorage) var drawingData: Data? = nil
    @Attribute(.externalStorage) var notesAttributedData: Data? = nil
    @Attribute(.externalStorage) var audioRecording: Data? = nil
    var audioDuration: Double = 0
    var colorRed: Double = 0
    var colorGreen: Double = 0
    var colorBlue: Double = 0
    var colorAlpha: Double = 1
    var dueDate: Date = Date()
    var notify: Bool = false
    var addToCalendar: Bool = false
    var eventDuration: Double = 1
    var completed: Bool = false
    var completedAt: Date? = nil
    var createdAt: Date = Date()
    var eventIdentifier: String? = nil
    var order: Int = 0
    var project: Project? = nil
    
    @Relationship(deleteRule: .cascade, inverse: \Checklist.task)
    var checklistItems: [Checklist]? = []
    
    @Relationship(deleteRule: .nullify, inverse: \Tag.tasks)
    var tags: [Tag]? = []
    
    @Relationship(inverse: \TaskItem.dependents)
    var dependsOn: [TaskItem]? = []
    
    var dependents: [TaskItem]? = []
    
    #Index<TaskItem>([\.dueDate, \.completed])
    
    var hasChecklistItems: Bool {
        !(checklistItems?.isEmpty ?? true)
    }
    
    var completedChecklistItems: Float {
        Float(checklistItems?.filter(\.completed).count ?? 0)
    }
    
    var totalChecklistItems: Float {
        Float(checklistItems?.count ?? 0)
    }
    
    var notNullChecklist: [Checklist] { checklistItems ?? [] }
    
    var notNullTags: [Tag] { tags ?? [] }
    
    var notNullDependsOn: [TaskItem] { dependsOn ?? [] }
    
    var isBlocked: Bool {
        notNullDependsOn.contains(where: { $0.completed == false })
    }
    
    var firstIncompleteDependency: TaskItem? {
        notNullDependsOn
            .filter { $0.completed == false }
            .sorted(by: { $0.order < $1.order })
            .first
    }
    
    var hasDrawing: Bool { drawingData != nil }
    
    var hasAudioRecording: Bool { audioRecording != nil }
    
    var attributedNotes: AttributedString {
        get {
            if let data = notesAttributedData,
               let decoded = try? JSONDecoder().decode(AttributedString.self, from: data) {
                return decoded
            }
            return AttributedString(notes)
        }
        set {
            notesAttributedData = try? JSONEncoder().encode(newValue)
            notes = String(newValue.characters[...])
        }
    }
    
    var isOverdue: Bool {
        completed == false && dueDate.compare(.now) == .orderedAscending
    }
    
    var color: Color {
        get { Color(red: colorRed, green: colorGreen, blue: colorBlue, opacity: colorAlpha) }
        set {
            #if canImport(UIKit)
            var r: CGFloat = 0
            var g: CGFloat = 0
            var b: CGFloat = 0
            var a: CGFloat = 1
            UIColor(newValue).getRed(&r, green: &g, blue: &b, alpha: &a)
            colorRed = Double(r)
            colorGreen = Double(g)
            colorBlue = Double(b)
            colorAlpha = Double(a)
            #else
            let resolved = newValue.resolve(in: EnvironmentValues())
            colorRed = Double(resolved.red)
            colorGreen = Double(resolved.green)
            colorBlue = Double(resolved.blue)
            colorAlpha = Double(resolved.opacity)
            #endif
        }
    }
    
    var hasAttachments: Bool { !images.isEmpty || !documents.isEmpty || drawingData != nil }
    
    init(
        title: String,
        notes: String,
        dueDate: Date,
        notify: Bool,
        images: [Data] = [],
        documents: [Data] = [],
        documentNames: [String] = [],
        color: Color = .primary,
        checklist: [Checklist] = [],
        tags: [Tag] = []
    ) {
        self.title = title
        self.notes = notes
        self.images = images
        self.documents = documents
        self.documentNames = documentNames
        self.color = color
        self.dueDate = dueDate
        self.notify = notify
        self.checklistItems = checklist
        self.tags = tags
        self.completed = false
        self.completedAt = nil
        self.createdAt = .now
    }
}
