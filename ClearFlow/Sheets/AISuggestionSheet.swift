//
//  AISuggestionSheet.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 27/04/26.
//

import SwiftUI
import SwiftData
import FoundationModels

// MARK: - Generable Types

@Generable(description: "A checklist step for completing a task")
struct GeneratedChecklistItem {
    @Guide(description: "A short, actionable step title")
    var title: String
}

@Generable(description: "A task suggestion with title, notes, and optional checklist steps")
struct GeneratedTask {
    @Guide(description: "A short, clear task title")
    var title: String
    
    @Guide(description: "A brief note explaining the task purpose")
    var notes: String
    
    @Guide(description: "Actionable checklist steps to complete the task", .count(1...5))
    var checklistItems: [GeneratedChecklistItem]
}

@Generable(description: "A list of suggested tasks based on a user goal")
struct GeneratedTaskList {
    @Guide(description: "The suggested tasks", .count(1...10))
    var tasks: [GeneratedTask]
}

@Generable(description: "A list of checklist steps for completing a task")
struct GeneratedChecklist {
    @Guide(description: "Actionable checklist steps to complete the task", .count(2...10))
    var items: [GeneratedChecklistItem]
}

@Generable(description: "A subtask broken down from a larger task")
struct GeneratedSubtask {
    @Guide(description: "A short, clear subtask title (3-7 words)")
    var title: String
    
    @Guide(description: "A brief note explaining what this subtask involves")
    var notes: String
}

@Generable(description: "A list of subtasks broken down from a larger task")
struct GeneratedSubtaskList {
    @Guide(description: "The subtasks", .count(2...5))
    var subtasks: [GeneratedSubtask]
}

// MARK: - AI Suggestion Sheet

struct AISuggestionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @State private var goal: String = ""
    @State private var isGenerating: Bool = false
    @State private var generatedTasks: [GeneratedTask] = []
    @State private var selectedTasks: Set<Int> = []
    @State private var taskDueDates: [Int: Date] = [:]
    @State private var errorMessage: String?
    @State private var showError: Bool = false
    @State private var isSaving: Bool = false
    
    @FocusState private var focused: Bool
    
    private var model: SystemLanguageModel { .default }
    
    private var isModelAvailable: Bool {
        model.availability == .available
    }
    
    private var canGenerate: Bool {
        goal.trimmingCharacters(in: .whitespacesAndNewlines).count >= 3 && !isGenerating
    }
    
    let selectedDate: Date
    
    var body: some View {
        NavigationStack {
            ZStack {
                switch model.availability {
                case .available:
                    suggestionContent
                case .unavailable(.appleIntelligenceNotEnabled):
                    ContentUnavailableView {
                        Label("Apple Intelligence Required", systemImage: "brain")
                    } description: {
                        Text("Turn on Apple Intelligence in Settings to use AI suggestions.")
                    }
                default:
                    ContentUnavailableView {
                        Label("Not Available", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text("AI suggestions are not available on this device.")
                    }
                }
            }
            .navigationTitle("AI Suggestions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem {
                    Button(role: .close) { dismiss() }
                }
                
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
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "Something went wrong. Please try again.")
            }
        }
    }
    
    // MARK: - Suggestion Content
    
    @ViewBuilder
    private var suggestionContent: some View {
        List {
            VStack(alignment: .leading, spacing: 12) {
                Text("What do you want to achieve?")
                    .font(.title2)
                    .accessibilityAddTraits(.isHeader)
                
                TextField("Describe your goal or what you need to get done...", text: $goal, axis: .vertical)
                    .focused($focused)
                    .lineLimit(5...10)
                    .multilineTextAlignment(.leading)
                    .textInputAutocapitalization(.sentences)
                    .font(.body)
                    .padding()
                    .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                
                Button {
                    generateTasks()
                } label: {
                    if isGenerating {
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                            
                            Text("Generating...")
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        Label("Generate Tasks", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                            .contentShape(.rect)
                            .foregroundStyle(.primary)
                    }
                }
                .buttonStyle(.glass)
                .tint(.primary)
                .disabled(!canGenerate)
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            
            if generatedTasks.isEmpty == false {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Suggested Tasks")
                        .font(.title2)
                        .accessibilityAddTraits(.isHeader)
                    
                    Text("Tap to select which tasks to create")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                ForEach(Array(generatedTasks.enumerated()), id: \.offset) { index, task in
                    Button {
                        toggleSelection(of: index)
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: selectedTasks.contains(index) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selectedTasks.contains(index) ? .green : .secondary)
                                .contentTransition(.symbolEffect(.replace))
                                .accessibilityHidden(true)
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text(task.title)
                                    .font(.headline)
                                    .accessibilityAddTraits(selectedTasks.contains(index) ? [.isButton, .isSelected] : .isButton)
                                    .accessibilityAction { toggleSelection(of: index) }
                                
                                Text(task.notes)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                                
                                if task.checklistItems.isEmpty == false {
                                    VStack(alignment: .leading, spacing: 4) {
                                        ForEach(Array(task.checklistItems.enumerated()), id: \.offset) { _, item in
                                            HStack(spacing: 6) {
                                                Image(systemName: "circle")
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .accessibilityHidden(true)
                                                
                                                Text(item.title)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                    .padding(.top, 2)
                                }
                                
                                DatePicker(
                                    "Due Date",
                                    selection: Binding(
                                        get: { taskDueDates[index] ?? selectedDate },
                                        set: { taskDueDates[index] = $0 }
                                    )
                                )
                                .datePickerStyle(.compact)
                                .padding(.top, 4)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    // The row holds a date picker, so its parts stay separate elements; the title toggles the selection.
                    .accessibilityElement(children: .contain)
                    .listRowBackground(Color.clear)
                }
                
                Button {
                    saveTasks()
                } label: {
                    if isSaving {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Create \(selectedTasks.count) Task\(selectedTasks.count == 1 ? "" : "s")")
                            .frame(maxWidth: .infinity)
                            .contentShape(.rect)
                    }
                }
                .buttonStyle(.glass)
                .tint(.green)
                .disabled(selectedTasks.isEmpty || isSaving)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .padding(.top)
            }
        }
        .listStyle(.plain)
        .scrollIndicators(.hidden)
    }
    
    private func toggleSelection(of index: Int) {
        withAnimation {
            if selectedTasks.contains(index) {
                selectedTasks.remove(index)
            } else {
                selectedTasks.insert(index)
            }
        }
    }
    
    // MARK: - Generate Tasks
    
    private func generateTasks() {
        isGenerating = true
        generatedTasks = []
        selectedTasks = []
        focused = false
        
        Task {
            defer { isGenerating = false }
            
            do {
                let tasks = try await generateWithRetry(goal: goal)
                
                withAnimation(reduceMotion ? nil : .bouncy) {
                    generatedTasks = tasks
                    selectedTasks = Set(0..<generatedTasks.count)
                    taskDueDates = Dictionary(
                        uniqueKeysWithValues: generatedTasks.indices.map { ($0, selectedDate) }
                    )
                }
            } catch {
                errorMessage = "Failed to generate suggestions. Please try again with a more specific goal."
                showError = true
            }
        }
    }
    
    private func generateWithRetry(goal: String, maxAttempts: Int = 2) async throws -> [GeneratedTask] {
        let session = LanguageModelSession(
            instructions: """
            You are a task planner. Given a user goal, generate a practical to-do list. \
            Focus on concrete, actionable tasks rather than abstract concepts. \
            If the goal is broad, pick the most important actions to get started. \
            Each task must have a short title (3-7 words), a one-sentence note, \
            and 1-5 short checklist steps. Keep titles and steps simple and direct.
            """
        )
        
        var lastError: Error?
        
        for _ in 0..<maxAttempts {
            do {
                let response = try await session.respond(
                    to: goal,
                    generating: GeneratedTaskList.self
                )
                return response.content.tasks
            } catch {
                lastError = error
            }
        }
        
        throw lastError!
    }
    
    // MARK: - Save Tasks
    
    private func saveTasks() {
        isSaving = true
        
        let tasksToCreate = selectedTasks.sorted().compactMap { index in
            generatedTasks.indices.contains(index) ? (index, generatedTasks[index]) : nil
        }
        
        for (index, generated) in tasksToCreate {
            let dueDate = taskDueDates[index] ?? selectedDate
            
            var checklistItems: [Checklist] = []
            for (order, item) in generated.checklistItems.enumerated() {
                checklistItems.append(Checklist(title: item.title, order: order + 1))
            }
            
            let taskItem = TaskItem(
                title: generated.title,
                notes: generated.notes,
                dueDate: dueDate,
                notify: false,
                checklist: checklistItems
            )
            
            for item in checklistItems {
                item.task = taskItem
                modelContext.insert(item)
            }
            
            modelContext.insert(taskItem)
        }
        
        do {
            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = "Failed to save tasks. Please try again."
            showError = true
            isSaving = false
        }
    }
}

// MARK: - Preview

#Preview {
    AISuggestionSheet(selectedDate: .now)
}
