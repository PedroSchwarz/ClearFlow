//
//  TaskDetailsScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 02/04/26.
//

import SwiftUI
import SwiftData
import PencilKit
import QuickLook

struct TaskScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    @ScaledMetric(relativeTo: .body) private var checklistBulletSize: CGFloat = 12
    
    private var subscriptionService = SubscriptionsService.shared
    
    @State private var viewModel: TaskDetailViewModel
    @State private var showSubtaskSheet: Bool = false
    @State private var showFocusTimer: Bool = false
    @State private var shareURLs: TaskShareURLs?
    
    let onEdit: () -> Void
    let onNavigateToTask: (TaskItem) -> Void
    
    init(task: TaskItem, onEdit: @escaping () -> Void, onNavigateToTask: @escaping (TaskItem) -> Void = { _ in }) {
        _viewModel = State(wrappedValue: TaskDetailViewModel(task: task))
        self.onEdit = onEdit
        self.onNavigateToTask = onNavigateToTask
    }
    
    private var task: TaskItem { viewModel.task }

    private var shareFingerprint: String {
        let tagSig = task.notNullTags.map(\.label).joined(separator: "|")
        let checklistSig = task.notNullChecklist
            .map { "\($0.order):\($0.completed ? 1 : 0):\($0.title)" }
            .joined(separator: "|")
        return [
            task.title,
            task.notes,
            ISO8601DateFormatter().string(from: task.dueDate),
            task.completed ? "1" : "0",
            "img\(task.images.count)",
            "doc\(task.documents.count)",
            "audio\(task.audioRecording?.count ?? 0)",
            "draw\(task.drawingData?.count ?? 0)",
            tagSig,
            checklistSig
        ].joined(separator: "::")
    }
    
    var body: some View {
        let isPremium = subscriptionService.isPremium

        ScreenBackground {
            taskList(isPremium: isPremium)
        }
        .onChange(of: viewModel.duplicate) { _, newValue in
            viewModel.handleDuplicateChange(newValue)
        }
        .task(id: shareFingerprint) {
            shareURLs = try? task.makeShareURLs()
        }
        .fullScreenCover(isPresented: $viewModel.showImageCarousel) {
            FullScreenImageCarousel(
                images: task.images,
                selectedIndex: $viewModel.selectedImageIndex
            )
        }
        .quickLookPreview($viewModel.previewDocumentURL)
        .fullScreenCover(isPresented: $showFocusTimer) {
            FocusTimerScreen(task: task)
        }
        .sheet(isPresented: $showSubtaskSheet) {
            AISubtaskSheet(task: task)
        }
        .toolbar { toolbarContent(isPremium: isPremium) }
        .safeAreaInset(edge: .top) {
            topInset(isPremium: isPremium)
        }
        .sheet(isPresented: $viewModel.showProjectPicker) {
            ProjectPickerSheet { project in
                viewModel.moveToProject(project, context: modelContext)
            }
        }
        .sheet(isPresented: $viewModel.showMoveToCalendarSheet) {
            MoveToCalendarSheet(
                date: $viewModel.moveToCalendarDate,
                onCancel: { viewModel.showMoveToCalendarSheet = false },
                onConfirm: { viewModel.moveToCalendar(context: modelContext) }
            )
        }
    }

    @ViewBuilder
    private func taskList(isPremium: Bool) -> some View {
        List {
            if task.notNullTags.isEmpty == false {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 16) {
                            ForEach(task.notNullTags) { tag in
                                Text(tag.label)
                                    .contrastAwareForeground(task.color)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal)
                                    .background {
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(style: .init(lineWidth: 1))
                                            .fill(task.color)
                                    }
                            }
                        }
                    }
                    .contentMargins(.horizontal, 16)
                    .scrollIndicators(.hidden)
                    .listRowSeparator(.hidden)
                    .listRowInsets(.all, .zero)
                    .listRowBackground(Color.clear)
                }
                
                HStack(spacing: 16) {
                    Button {
                        viewModel.toggleTaskCompleted(context: modelContext)
                    } label: {
                        Label {
                            Text(task.completed ? "Mark as Incomplete" : "Mark as Complete")
                        } icon: {
                            Image(systemName: task.completed ? "xmark.circle" : "checkmark.circle")
                                .foregroundStyle(task.completed ? .orange : .green)
                        }
                        .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.glass)
                    .onAppear { viewModel.setShowTopToggle(false) }
                    .onDisappear { viewModel.setShowTopToggle(true) }
                    
                    Spacer()
                    
                    if task.notify {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(Color.accentColor)
                            .accessibilityLabel("Notification on")
                    }
                    
                    Image(systemName: "circle.fill")
                        .foregroundStyle(task.color)
                        .shadow(radius: 2)
                        .accessibilityHidden(true)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            
            if task.project == nil {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            Text(task.isOverdue ? "Is Overdue" : task.completed ? "Completed" : "In Progress")
                                .font(.headline)
                                .contrastAwareForeground(task.isOverdue ? .red : task.completed ? .green : .accentColor)
                            
                            Spacer()
                            
                            Text("Due time:")
                                .font(.callout)
                            
                            Text(task.dueDate, format: .dateTime.hour().minute())
                                .font(.callout)
                                .bold()
                                .contrastAwareForeground(task.isOverdue ? .red : .primary)
                        }
                        .accessibilityElement(children: .combine)
                        
                        if task.completed, let completedAt = task.completedAt {
                            HStack(spacing: 4) {
                                Text("Completed at")
                                
                                if isPremium {
                                    Text(completedAt, format: .dateTime.day().month().hour().minute())
                                        .bold()
                                } else {
                                    Text(completedAt, format: .dateTime.hour().minute())
                                        .bold()
                                }
                            }
                            .font(.callout)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    
                    Group {
                        if task.notes.isEmpty {
                            Text("No notes provided")
                                .font(.headline.weight(.regular))
                        } else {
                            Text(task.attributedNotes)
                                .font(.headline.weight(.regular))
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.systemGray6), in: .rect(cornerRadius: 8))
                    
                    if task.project == nil {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Toggle(isOn: $viewModel.duplicate) {
                                    Label {
                                        Text("Duplicate Task")
                                    } icon: {
                                        Image(systemName: viewModel.duplicate ? "document.on.document.fill" : "document.on.document")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 16, height: 16)
                                            .contentTransition(.symbolEffect(.replace))
                                    }
                                    .foregroundStyle(Color.accentColor)
                                }
                                .toggleStyle(.button)
                                .disabled(isPremium == false)
                                .opacity(isPremium == false ? 0.5 : 1)
                                .animation(.none, value: viewModel.duplicate)
                                
                                Spacer(minLength: 32)
                                
                                if viewModel.showDuplicationConfirmation {
                                    Image(systemName: "checkmark.circle")
                                        .foregroundStyle(.green)
                                        .transition(.opacity)
                                        .accessibilityLabel("Task duplicated")
                                }
                            }
                            
                            if viewModel.duplicate {
                                DatePicker("For date", selection: $viewModel.duplicateDate)
                                    .font(.body)
                                    .datePickerStyle(.compact)
                                    .transition(.blurReplace)
                                
                                Button {
                                    viewModel.duplicateTask(context: modelContext)
                                } label: {
                                    Text("Duplicate")
                                        .frame(maxWidth: .infinity)
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.glass)
                                .tint(.green)
                                .disabled(viewModel.canDuplicate == false)
                                .transition(.blurReplace)
                            }
                        }
                        .animation(.smooth, value: viewModel.duplicate)
                        .disabled(viewModel.isDuplicating)
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                if task.project != nil, task.notNullDependsOn.isEmpty == false {
                    Text("Depends On")
                        .font(.title2)
                        .accessibilityAddTraits(.isHeader)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    
                    ForEach(task.notNullDependsOn.sorted(by: { $0.order < $1.order })) { dependency in
                        Button {
                            onNavigateToTask(dependency)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: dependency.completed ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(dependency.completed ? .green : .primary)
                                    .accessibilityHidden(true)
                                
                                Text(dependency.title)
                                    .strikethrough(dependency.completed)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 8)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.roundedRectangle(radius: 12))
                        .accessibilityValue(dependency.completed ? Text("Completed") : Text("Not completed"))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(.top, .zero)
                        .listRowInsets(.bottom, 8)
                    }
                }
                
                if task.hasAudioRecording, let data = task.audioRecording {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Audio Note")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        AudioPlayerView(
                            data: data,
                            duration: task.audioDuration,
                            onDeleteAudio: nil
                        )
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                if task.images.isEmpty == false {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Images")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        LazyVGrid(columns: .init(repeating: .init(.flexible(), spacing: 16), count: 2), spacing: 16) {
                            ForEach(Array(task.images.enumerated()), id: \.offset) { index, data in
                                Button {
                                    viewModel.selectedImageIndex = index
                                    viewModel.showImageCarousel = true
                                } label: {
                                    ImagePreview(data: data, maxHeight: horizontalSizeClass == .regular ? 150 : 100)
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Image \(index + 1) of \(task.images.count)")
                                .disabled(isPremium == false)
                            }
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                if task.hasDrawing, let data = task.drawingData, let drawing = try? PKDrawing(data: data) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Drawing")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        Image(uiImage: drawing.image(from: drawing.bounds, scale: 2.0))
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: 400)
                            .padding()
                            .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                            .accessibilityLabel("Drawing")
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                if task.documents.isEmpty == false {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Documents")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        ForEach(Array(task.documentNames.enumerated()), id: \.offset) { index, name in
                            Button {
                                viewModel.previewDocument(at: index)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "doc.text.fill")
                                        .font(.title2)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 32)
                                        .accessibilityHidden(true)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(name)
                                            .font(.callout.weight(.medium))
                                            .lineLimit(1)
                                        
                                        Text(viewModel.documentSizeString(for: index))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    Spacer()
                                }
                                .padding(12)
                                .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .disabled(isPremium == false)
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                if task.notNullChecklist.isEmpty == false {
                    VStack(alignment: .leading) {
                        Text("Checklist")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                            .tint(.green)
                            .accessibilityLabel("Checklist")
                            .accessibilityValue("\(Int(task.completedChecklistItems)) of \(Int(task.totalChecklistItems)) completed")
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    let sortedChecklist = task.notNullChecklist.sorted(by: { $0.order < $1.order })
                    ForEach(sortedChecklist) { checklist in
                        HStack(alignment: .center, spacing: 16) {
                            Image(systemName: checklist.completed ? "circle.fill" : "circle")
                                .resizable()
                                .scaledToFit()
                                .frame(width: checklistBulletSize)
                                .contentTransition(.symbolEffect(.replace))
                                .foregroundStyle(checklist.completed ? .green : .primary)
                                .accessibilityHidden(true)
                            
                            Text(checklist.title)
                                .strikethrough(checklist.completed)
                            
                            Spacer()
                        }
                        .swipeActions(edge: .leading) {
                            Button(checklist.completed ? "Mark Incomplete" : "Mark Complete",
                                   systemImage: checklist.completed ? "xmark" : "checkmark") {
                                viewModel.toggleChecklistItemCompleted(checklistItem: checklist, context: modelContext)
                            }
                            .tint(checklist.completed ? .orange : .green)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(checklist.completed ? Text("Completed") : Text("Not completed"))
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction {
                            viewModel.toggleChecklistItemCompleted(checklistItem: checklist, context: modelContext)
                        }
                        .accessibilityAction(named: "Move Up") {
                            guard let index = sortedChecklist.firstIndex(where: { $0.id == checklist.id }), index > 0 else { return }
                            viewModel.reorderChecklistItems(from: IndexSet(integer: index), to: index - 1, context: modelContext)
                        }
                        .accessibilityAction(named: "Move Down") {
                            guard let index = sortedChecklist.firstIndex(where: { $0.id == checklist.id }), index < sortedChecklist.count - 1 else { return }
                            viewModel.reorderChecklistItems(from: IndexSet(integer: index), to: index + 2, context: modelContext)
                        }
                    }
                    .onMove { viewModel.reorderChecklistItems(from: $0, to: $1, context: modelContext) }
                    .onDelete { viewModel.deleteChecklistItems(at: $0, context: modelContext) }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
        }
        .contentMargins(.bottom, 16)
        .listStyle(.plain)
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private func topInset(isPremium: Bool) -> some View {
        VStack(alignment: .leading) {
            Text(task.title)
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)

            let actionsLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: .zero))
            
            actionsLayout {
                if isPremium {
                    Button {
                        showFocusTimer = true
                    } label: {
                        Label("Focus", systemImage: "timer")
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.glass)
                    .tint(.accentColor)
                }

                if task.eventIdentifier != nil {
                    Button {
                        CalendarService.shared.openEventInCalendar(date: task.dueDate)
                    } label: {
                        Label("View in Calendar", systemImage: "calendar")
                            .padding(2)
                    }
                    .labelStyle(.iconOnly)
                    .buttonBorderShape(.circle)
                    .buttonStyle(.glass)
                    .tint(.red)
                }

                if dynamicTypeSize.isAccessibilitySize == false {
                    Spacer()
                }

                if viewModel.showTopToggle {
                    Button {
                        viewModel.toggleTaskCompleted(context: modelContext)
                    } label: {
                        Label {
                            Text(task.completed ? "Mark as Incomplete" : "Mark as Complete")
                        } icon: {
                            Image(systemName: task.completed ? "xmark.circle" : "checkmark.circle")
                                .foregroundStyle(task.completed ? .orange : .green)
                        }
                        .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .padding([.horizontal, .bottom])
        .background(.bar)
    }

    @ToolbarContentBuilder
    private func toolbarContent(isPremium: Bool) -> some ToolbarContent {
        if isPremium && AISubtaskService.shared.isAvailable {
            ToolbarItem {
                Button("Break into Subtasks", systemImage: "sparkles") {
                    showSubtaskSheet = true
                }
            }
        }
          
        ToolbarTitleMenu {
            if task.project == nil {
                Button("Move to Project", systemImage: "rectangle.3.group.dashed") {
                    viewModel.showProjectPicker = true
                }
            } else {
                Button("Move to Calendar", systemImage: "calendar.badge.plus") {
                    viewModel.prepareMoveToCalendar()
                }
            }
            
            if let urls = shareURLs {
                shareMenu(urls: urls)
            }
        }

        ToolbarItem {
            Button("Edit Task", systemImage: "pencil", action: onEdit)
        }

        if task.project == nil {
            ToolbarItem(placement: .principal) {
                Text(task.dueDate, format: .dateTime.day().month().year())
            }
        } else {
            ToolbarItem(placement: .principal) {
                Text("Options")
            }
        }
    }

    @ViewBuilder
    private func shareMenu(urls: TaskShareURLs) -> some View {
        let hasAttachments = urls.images.isEmpty == false
            || urls.audio != nil
            || urls.documents.isEmpty == false

        Menu {
            if hasAttachments {
                ShareLink("Share All", items: urls.all)
            }

            ShareLink("Share Text", item: urls.text)

            if urls.images.isEmpty == false {
                ShareLink("Share Images", items: urls.images)
            }

            if let audio = urls.audio {
                ShareLink("Share Audio", item: audio)
            }

            if urls.documents.isEmpty == false {
                ShareLink("Share Documents", items: urls.documents)
            }
        } label: {
            Label("Share Task", systemImage: "square.and.arrow.up")
        }
    }
}

#Preview {
    TaskScreen(task: .init(title: "Task 2", notes: "", dueDate: .now, notify: false, images: [], color: Color.app, checklist: [])) { }
}
// MARK: - Project Picker Sheet

private struct ProjectPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \Project.createdAt, order: .reverse) private var projects: [Project]

    let onSelect: (Project) -> Void
    
    private var columns: [GridItem] {
        let minWidth: CGFloat = horizontalSizeClass == .regular ? 200 : 160
        return [GridItem(.adaptive(minimum: minWidth), spacing: 16)]
    }

    var body: some View {
        NavigationStack {
            Group {
                if projects.isEmpty {
                    ContentUnavailableView {
                        Label("No projects yet", systemImage: "folder")
                    } description: {
                        Text("Create a project from the Projects tab first.")
                            .multilineTextAlignment(.center)
                    }
                } else {
                    List {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(projects) { project in
                                ProjectCardButton(project: project) {
                                    onSelect(project)
                                    dismiss()
                                }
                            }
                            .listRowSeparator(.hidden)
                        }
                        .listRowSeparator(.hidden)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Move to Project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Move to Calendar Sheet

private struct MoveToCalendarSheet: View {
    @Binding var date: Date
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Due Date", selection: $date)
                    .datePickerStyle(.graphical)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.all, .zero)
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Move to Calendar")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Move", action: onConfirm)
                }
            }
        }
        .presentationDetents([.large])
    }
}

