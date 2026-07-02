//
//  WatchTaskDetailScreen.swift
//  ClearFlowWatch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import SwiftUI
import SwiftData

struct WatchTaskDetailScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    @State var viewModel: WatchTaskDetailViewModel
    
    var body: some View {
        @Bindable var viewModel = viewModel
        
        List {
            TaskHeaderSection(task: viewModel.task)

            if viewModel.task.project == nil {
                TaskStatusSection(task: viewModel.task)
            } else if viewModel.task.completed, let completedAt = viewModel.task.completedAt {
                TaskCompletedStatusSection(completedAt: completedAt)
            }

            if viewModel.task.project != nil, viewModel.task.notNullDependsOn.isEmpty == false {
                TaskDependenciesSection(dependencies: viewModel.task.notNullDependsOn)
            }
            
            if viewModel.task.notify {
                Label("Reminder enabled", systemImage: "bell.fill")
                    .font(.caption)
                    .foregroundStyle(.blue)
            }
            
            if viewModel.task.eventIdentifier != nil {
                Label("Calendar event", systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            
            if !viewModel.task.notes.isEmpty {
                Section("Notes") {
                    Text(viewModel.task.notes)
                        .font(.subheadline)
                }
            }
            
            if viewModel.task.hasAudioRecording, let data = viewModel.task.audioRecording {
                Section("Audio Note") {
                    WatchAudioPlayerView(data: data, duration: viewModel.task.audioDuration)
                }
            }
            
            if !viewModel.task.images.isEmpty {
                TaskImagesSection(
                    images: viewModel.task.images,
                    onSelectImage: { viewModel.selectImage(at: $0) }
                )
            }
            
            if !viewModel.task.documents.isEmpty {
                TaskDocumentsSection(
                    documents: viewModel.task.documents,
                    documentNames: viewModel.task.documentNames
                )
            }
            
            if viewModel.task.hasChecklistItems {
                TaskChecklistSection(
                    task: viewModel.task,
                    onToggle: { viewModel.toggleChecklistItem($0, context: modelContext) }
                )
            }
            
            Section {
                NavigationLink(value: WatchRoute.focusTimer(viewModel.task)) {
                    Label("Start Focus", systemImage: "timer")
                        .foregroundStyle(.blue)
                }
                
                Button(action: { viewModel.toggleTaskCompleted(context: modelContext) }) {
                    Label {
                        Text(viewModel.task.completed ? "Mark as Incomplete" : "Mark as Complete")
                    } icon: {
                        Image(systemName: viewModel.task.completed ? "xmark.circle" : "checkmark.circle")
                            .foregroundStyle(viewModel.task.completed ? .orange : .green)
                    }
                    .contentTransition(.symbolEffect(.replace))
                }
            }
        }
        .navigationTitle("Details")
        .sheet(isPresented: $viewModel.showImageSheet) {
            if let index = viewModel.selectedImageIndex,
               viewModel.task.images.indices.contains(index),
               let uiImage = UIImage(data: viewModel.task.images[index]) {
                NavigationStack {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 8))
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Close") {
                                    viewModel.dismissImageSheet()
                                }
                            }
                        }
                }
            }
        }
    }
}

// MARK: - Header Section

private struct TaskHeaderSection: View {
    let task: TaskItem
    
    var body: some View {
        HStack(alignment: .top) {
            Text(task.title)
                .font(.title3)
            
            Spacer(minLength: 4)
            
            Image(systemName: "circle.fill")
                .foregroundStyle(task.color)
                .shadow(radius: 2)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Completed Status Section

private struct TaskCompletedStatusSection: View {
    let completedAt: Date

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.circle")
                .font(.caption)
                .foregroundStyle(.green)

            Text("Completed at")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(completedAt, format: .dateTime.hour().minute())
                .font(.caption.bold())
        }
        .listRowBackground(Color.clear)
    }
}

// MARK: - Dependencies Section

private struct TaskDependenciesSection: View {
    let dependencies: [TaskItem]

    var body: some View {
        Section("Depends on") {
            ForEach(dependencies) { dependency in
                HStack(spacing: 8) {
                    Image(systemName: dependency.completed ? "checkmark.circle.fill" : "lock.fill")
                        .font(.caption)
                        .foregroundStyle(dependency.completed ? .green : .orange)

                    Text(dependency.title)
                        .font(.subheadline)
                        .strikethrough(dependency.completed)
                        .foregroundStyle(dependency.completed ? .secondary : .primary)
                }
            }
        }
    }
}

// MARK: - Status Section

private struct TaskStatusSection: View {
    let task: TaskItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(task.isOverdue ? "Overdue" : task.completed ? "Completed" : "In Progress")
                .font(.subheadline.bold())
                .foregroundStyle(task.isOverdue ? .red : task.completed ? .green : .accentColor)
            
            Text(task.dueDate, format: .dateTime.day().month().year())
                .font(.caption)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .font(.caption)
                    .foregroundStyle(task.isOverdue ? .red : .primary)
                
                Text(task.dueDate, format: .dateTime.hour().minute())
                    .font(.caption.bold())
                    .foregroundStyle(task.isOverdue ? .red : .primary)
            }
            
            if task.completed, let completedAt = task.completedAt {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle")
                        .font(.caption)
                        .foregroundStyle(.green)
                    
                    Text("Completed at")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Text(completedAt, format: .dateTime.hour().minute())
                        .font(.caption.bold())
                }
            }
        }
        .listRowBackground(Color.clear)
    }
}

// MARK: - Images Section

private struct TaskImagesSection: View {
    let images: [Data]
    let onSelectImage: (Int) -> Void
    
    var body: some View {
        Section("Images") {
            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 8) {
                ForEach(images.indices, id: \.self) { index in
                    if let uiImage = UIImage(data: images[index]) {
                        Button("Image \(index + 1)") {
                            onSelectImage(index)
                        }
                        .buttonStyle(ImageThumbnailButtonStyle(image: uiImage))
                    }
                }
            }
        }
    }
}

private struct ImageThumbnailButtonStyle: ButtonStyle {
    let image: UIImage
    
    func makeBody(configuration: Configuration) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(height: 60)
            .clipShape(.rect(cornerRadius: 6))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Documents Section

private struct TaskDocumentsSection: View {
    let documents: [Data]
    let documentNames: [String]
    
    var body: some View {
        Section("Documents") {
            ForEach(documentNames.indices, id: \.self) { index in
                HStack(spacing: 8) {
                    Image(systemName: "doc.text.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(documentNames[index])
                            .font(.caption)
                            .lineLimit(1)
                        
                        if documents.indices.contains(index) {
                            let size = Int64(documents[index].count)
                            Text(size, format: .byteCount(style: .file))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Checklist Section

private struct TaskChecklistSection: View {
    let task: TaskItem
    let onToggle: (Checklist) -> Void
    
    var body: some View {
        Section("Checklist") {
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(
                    value: task.completedChecklistItems,
                    total: task.totalChecklistItems
                )
                .tint(.green)
                
                Text("\(Int(task.completedChecklistItems)) of \(Int(task.totalChecklistItems)) completed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            let sortedChecklist = task.notNullChecklist.sorted { $0.order < $1.order }
            
            ForEach(sortedChecklist) { item in
                Button {
                    onToggle(item)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: item.completed ? "checkmark.circle.fill" : "circle")
                            .font(.caption)
                            .foregroundStyle(item.completed ? .green : .secondary)
                            .contentTransition(.symbolEffect(.replace))

                        Text(item.title)
                            .font(.subheadline)
                            .strikethrough(item.completed)
                            .foregroundStyle(item.completed ? .secondary : .primary)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
