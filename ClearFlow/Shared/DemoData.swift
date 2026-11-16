//
//  DemoData.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 16/11/26.
//

#if DEBUG
import Foundation
import SwiftData
import SwiftUI

/// Debug-only sample data for App Store screenshots and preview videos.
///
/// Launch with: `-CFDemoMode YES -CFDemoRoute <route> -showTutorial NO -useFaceID NO`
/// Optional: set the `CF_DEMO_IMAGES` environment variable to a folder of images
/// to attach to the featured task.
///
/// Demo data lives in an in-memory store with CloudKit disabled, so it never reaches iCloud.
enum DemoData {
    enum Route: String {
        case tasks, task, newTask, ai, settings, projects, project, mindMap
    }

    static let featuredTaskTitle = "Plan Weekend Trip"
    static let featuredProjectName = "Portfolio Website"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: "CFDemoMode")
    }

    static var route: Route? {
        guard isEnabled, let value = UserDefaults.standard.string(forKey: "CFDemoRoute") else { return nil }
        return Route(rawValue: value)
    }

    static var opensProjectsTab: Bool {
        switch route {
        case .projects, .project, .mindMap: true
        default: false
        }
    }

    // MARK: Routing

    /// Route to push on the Daily Tasks tab, if the demo route targets it.
    static func homeRoute(in tasks: [TaskItem]) -> ClearFlow.Route? {
        switch route {
        case .task:
            tasks.first(where: { $0.title == featuredTaskTitle }).map { .task(task: $0) }
        case .newTask:
            .saveTask(task: nil)
        case .settings:
            .settings
        default:
            nil
        }
    }

    /// Route to push on the Projects tab, if the demo route targets it.
    static func projectsRoute(in projects: [Project]) -> ClearFlow.Route? {
        guard let project = projects.first(where: { $0.name == featuredProjectName }) else { return nil }
        switch route {
        case .project: return .project(project)
        case .mindMap: return .mindMap(project)
        default: return nil
        }
    }

    // MARK: Container

    static func makeContainer() -> ModelContainer {
        let schema = Schema([TaskItem.self, Checklist.self, Tag.self, Project.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            seed(into: container.mainContext)
            return container
        } catch {
            fatalError("Could not create demo ModelContainer: \(error)")
        }
    }

    // MARK: Seed

    static func seed(into context: ModelContext) {
        let work = Tag(label: "Work")
        let home = Tag(label: "Home")
        let health = Tag(label: "Health")
        [work, home, health].forEach { context.insert($0) }

        // Today
        insertTask(
            "Morning Workout", notes: "30 min run and a quick stretch.",
            day: 0, hour: 7, color: .career, tags: [health], completed: true,
            checklist: [("Warm up", true), ("5 km run", true), ("Stretch", true)],
            into: context
        )
        insertTask(
            "Team Standup", notes: "Share progress on the launch and flag blockers.",
            day: 0, hour: 9, minute: 30, color: .sky, tags: [work], completed: true,
            into: context
        )
        let featured = insertTask(
            featuredTaskTitle, notes: "Find a cozy getaway by the coast and book everything before Friday.",
            day: 0, hour: 12, color: .sunset, tags: [home],
            checklist: [("Pick a destination", true), ("Book the hotel", true), ("Rent a car", false), ("Pack the bags", false)],
            into: context
        )
        featured.images = demoImages()
        insertTask(
            "Review Q4 Budget", notes: "Compare spending against the plan and prepare notes for Monday.",
            day: 0, hour: 15, color: .financial, tags: [work],
            checklist: [("Export expenses", true), ("Update forecast", false), ("Write summary", false)],
            into: context
        )
        insertTask(
            "Grocery Run", notes: "Fruit, oat milk, coffee beans and pasta.",
            day: 0, hour: 18, color: .goods, tags: [home],
            checklist: [("Fruit", false), ("Oat milk", false), ("Coffee beans", false), ("Pasta", false)],
            into: context
        )
        insertTask(
            "Read 20 Pages", notes: "Keep the reading streak going.",
            day: 0, hour: 21, color: .places, tags: [health],
            into: context
        )

        // Other days, so the week calendar shows progress indicators
        insertTask("Dentist Appointment", notes: "", day: -2, hour: 10, color: .sky, tags: [health], completed: true, into: context)
        insertTask("Send Invoice", notes: "", day: -1, hour: 11, color: .financial, tags: [work], completed: true, into: context)
        insertTask("Call Mom", notes: "", day: -1, hour: 19, color: .sunset, tags: [home], into: context)
        insertTask("Yoga Class", notes: "", day: 1, hour: 8, color: .career, tags: [health], into: context)
        insertTask("Client Presentation", notes: "Rehearse the demo twice.", day: 1, hour: 14, color: .sky, tags: [work], into: context)
        insertTask("Pay Rent", notes: "", day: 2, hour: 9, color: .financial, tags: [home], into: context)

        // Projects
        insertProject(
            featuredProjectName, icon: "globe", color: .sky,
            steps: [
                ("Pick a domain name", true),
                ("Design the homepage", true),
                ("Write case studies", false),
                ("Build the site", false),
                ("Launch and share", false)
            ],
            into: context
        )
        insertProject(
            "Kitchen Renovation", icon: "house.fill", color: .sunset,
            steps: [
                ("Set the budget", true),
                ("Get three quotes", false),
                ("Choose materials", false),
                ("Schedule the work", false)
            ],
            into: context
        )
        insertProject(
            "Half Marathon", icon: "figure.run", color: .career,
            steps: [
                ("Register for the race", true),
                ("Build up to 10 km", true),
                ("Long runs every weekend", false),
                ("Race day", false)
            ],
            into: context
        )

        try? context.save()
    }

    // MARK: Helpers

    @discardableResult
    private static func insertTask(
        _ title: String,
        notes: String,
        day: Int,
        hour: Int,
        minute: Int = 0,
        color: Color,
        tags: [Tag] = [],
        completed: Bool = false,
        checklist: [(String, Bool)] = [],
        into context: ModelContext
    ) -> TaskItem {
        let task = TaskItem(title: title, notes: notes, dueDate: date(day: day, hour: hour, minute: minute), notify: false, color: color)
        context.insert(task)
        task.tags = tags
        task.completed = completed
        task.completedAt = completed ? task.dueDate : nil

        for (index, item) in checklist.enumerated() {
            let checklistItem = Checklist(title: item.0, order: index)
            checklistItem.completed = item.1
            context.insert(checklistItem)
            checklistItem.task = task
        }
        return task
    }

    private static func insertProject(
        _ name: String,
        icon: String,
        color: Color,
        steps: [(String, Bool)],
        into context: ModelContext
    ) {
        let project = Project(name: name, icon: icon, color: color)
        context.insert(project)

        // Each step depends on the previous one, so the mind map shows a clear chain.
        var previous: TaskItem?
        for (index, step) in steps.enumerated() {
            let task = insertTask(step.0, notes: "", day: index * 3 - 3, hour: 10, color: color, completed: step.1, into: context)
            task.project = project
            task.order = index
            if let previous { task.dependsOn = [previous] }
            previous = task
        }
    }

    private static func date(day: Int, hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        let shifted = calendar.date(byAdding: .day, value: day, to: start) ?? start
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: shifted) ?? shifted
    }

    /// Loads up to 3 images from the folder in `CF_DEMO_IMAGES`.
    private static func demoImages() -> [Data] {
        guard let path = ProcessInfo.processInfo.environment["CF_DEMO_IMAGES"] else { return [] }
        let folder = URL(filePath: path)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { ["jpg", "jpeg", "png", "heic"].contains($0.pathExtension.lowercased()) }
            .sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
            .prefix(3)
            .compactMap { try? Data(contentsOf: $0) }
            .compactMap { compressImageData($0) }
    }
}
#endif
