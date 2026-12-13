//
//  AISubtaskSheet.swift
//  ClearFlow
//

import SwiftUI
import SwiftData
import WidgetKit

struct AISubtaskSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    
    @State private var isGenerating: Bool = false
    @State private var generatedSubtasks: [GeneratedSubtask] = []
    @State private var selectedSubtasks: Set<Int> = []
    @State private var errorMessage: String?
    @State private var showError: Bool = false
    @State private var isSaving: Bool = false
    
    private let aiSubtaskService = AISubtaskService.shared
    
    let task: TaskItem
    
    var body: some View {
        NavigationStack {
            List {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Use Apple Intelligence to analyze your task and suggest a breakdown into smaller, independent subtasks — each with its own title and description.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(task.title)
                                .font(.title2)
                                .accessibilityAddTraits(.isHeader)
                            
                            Spacer()
                            
                            Text("Due: \(task.dueDate, format: .dateTime.month().day().hour().minute())")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        if task.notes.isEmpty == false {
                            Text(task.notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    if task.notNullChecklist.isEmpty == false {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            Text("Checklist")
                                .font(.title2)
                                .accessibilityAddTraits(.isHeader)
                            
                            ForEach(task.notNullChecklist) { checklist in
                                Text(checklist.title)
                                    .font(.subheadline.weight(.regular))
                            }
                        }
                        .padding(.top)
                    }
                    
                    Text("Generated subtasks will inherit the due date and color from this task. You can edit them individually after creation.")
                        .font(.caption)
                        .foregroundStyle(colorSchemeContrast == .increased ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tertiary))
                    
                    Button {
                        generateSubtasks()
                    } label: {
                        if isGenerating {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .controlSize(.small)
                                
                                Text("Generating...")
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            Label(generatedSubtasks.isEmpty ? "Generate Subtasks" : "Regenerate", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                                .contentShape(.rect)
                                .foregroundStyle(.primary)
                        }
                    }
                    .buttonStyle(.glass)
                    .tint(.primary)
                    .disabled(isGenerating)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                if generatedSubtasks.isEmpty == false {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Suggested Subtasks")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        Text("Tap to select which subtasks to create")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    ForEach(Array(generatedSubtasks.enumerated()), id: \.offset) { index, subtask in
                        Button {
                            withAnimation {
                                if selectedSubtasks.contains(index) {
                                    selectedSubtasks.remove(index)
                                } else {
                                    selectedSubtasks.insert(index)
                                }
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: selectedSubtasks.contains(index) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedSubtasks.contains(index) ? .green : .secondary)
                                    .contentTransition(.symbolEffect(.replace))
                                    .accessibilityHidden(true)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(subtask.title)
                                        .font(.headline)
                                    
                                    Text(subtask.notes)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(3)
                                }
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selectedSubtasks.contains(index) ? .isSelected : [])
                        .listRowBackground(Color.clear)
                    }
                    
                    Button {
                        saveSubtasks()
                    } label: {
                        if isSaving {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text("Create \(selectedSubtasks.count) Subtask\(selectedSubtasks.count == 1 ? "" : "s")")
                                .frame(maxWidth: .infinity)
                                .contentShape(.rect)
                        }
                    }
                    .buttonStyle(.glass)
                    .tint(.green)
                    .disabled(selectedSubtasks.isEmpty || isSaving)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .padding(.top)
                }
            }
            .listStyle(.plain)
            .scrollIndicators(.hidden)
            .navigationTitle("Break into Subtasks")
            .toolbar {
                ToolbarItem {
                    Button(role: .close) { dismiss() }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "Something went wrong. Please try again.")
            }
        }
    }
    
    // MARK: - Generate Subtasks
    
    private func generateSubtasks() {
        isGenerating = true
        generatedSubtasks = []
        selectedSubtasks = []
        
        Task {
            defer { isGenerating = false }
            
            do {
                let subtasks = try await aiSubtaskService.breakIntoSubtasks(title: task.title, notes: task.notes)
                
                withAnimation(reduceMotion ? nil : .bouncy) {
                    generatedSubtasks = subtasks
                    selectedSubtasks = Set(0..<generatedSubtasks.count)
                }
            } catch {
                errorMessage = "Failed to generate subtasks. Please try again."
                showError = true
            }
        }
    }
    
    // MARK: - Save Subtasks
    
    private func saveSubtasks() {
        isSaving = true
        
        let subtasksToCreate = selectedSubtasks.sorted().compactMap { index in
            generatedSubtasks.indices.contains(index) ? generatedSubtasks[index] : nil
        }
        
        for subtask in subtasksToCreate {
            let taskItem = TaskItem(
                title: subtask.title,
                notes: subtask.notes,
                dueDate: task.dueDate,
                notify: false,
                color: task.color
            )
            modelContext.insert(taskItem)
        }
        
        do {
            try modelContext.save()
            WidgetCenter.shared.reloadAllTimelines()
            dismiss()
        } catch {
            errorMessage = "Failed to save subtasks. Please try again."
            showError = true
            isSaving = false
        }
    }
}

#Preview {
    AISubtaskSheet(task: .init(title: "Plan a birthday party", notes: "For my friend's 30th birthday next month", dueDate: .now, notify: false))
}
