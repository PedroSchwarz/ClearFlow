import SwiftUI
import SwiftData

@MainActor
@Observable
final class SaveProjectViewModel {
    var name: String = ""
    var icon: String = "folder.fill"
    var color: Color = .accentColor
    private(set) var isSaving: Bool = false

    let project: Project?

    static let availableIcons: [String] = [
        "folder.fill",
        "briefcase.fill",
        "house.fill",
        "star.fill",
        "book.fill",
        "cart.fill",
        "airplane",
        "hammer.fill",
        "paintbrush.fill",
        "heart.fill",
        "leaf.fill",
        "bolt.fill"
    ]

    init(project: Project?) {
        self.project = project
        if let project {
            name = project.name
            icon = project.icon
            color = project.color
        }
    }

    var isFormValid: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false && isSaving == false
    }

    var isEditing: Bool {
        project != nil
    }

    func save(context: ModelContext, dismiss: DismissAction) {
        isSaving = true
        defer { isSaving = false }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        if let project {
            project.name = trimmedName
            project.icon = icon
            project.color = color
        } else {
            let newProject = Project(name: trimmedName, icon: icon, color: color)
            context.insert(newProject)
        }

        do {
            try context.save()
            dismiss()
        } catch {
            print("Unable to save project: \(error)")
        }
    }
}
