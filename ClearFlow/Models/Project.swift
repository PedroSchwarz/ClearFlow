import Foundation
import SwiftData
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

@Model
final class Project: Identifiable {
    var id: UUID = UUID()
    var name: String = ""
    var icon: String = "folder.fill"
    var colorRed: Double = 0
    var colorGreen: Double = 0
    var colorBlue: Double = 0
    var colorAlpha: Double = 1
    var createdAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \TaskItem.project)
    var tasks: [TaskItem]? = []

    var notNullTasks: [TaskItem] { tasks ?? [] }

    var sortedTasks: [TaskItem] {
        notNullTasks.sorted(by: { $0.order < $1.order })
    }

    var completedTasksCount: Int {
        notNullTasks.filter(\.completed).count
    }

    var totalTasksCount: Int {
        notNullTasks.count
    }

    var progress: Double {
        guard totalTasksCount > 0 else { return 0 }
        return Double(completedTasksCount) / Double(totalTasksCount)
    }

    var firstIncompleteTask: TaskItem? {
        sortedTasks.first(where: { $0.completed == false })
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

    init(
        name: String,
        icon: String = "folder.fill",
        color: Color = .accentColor
    ) {
        self.name = name
        self.icon = icon
        self.color = color
        self.createdAt = .now
    }
}
