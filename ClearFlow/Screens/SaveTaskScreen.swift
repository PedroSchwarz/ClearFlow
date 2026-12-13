//
//  SaveTaskScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import SwiftData
import PencilKit
import UniformTypeIdentifiers

struct SaveTaskScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    @Bindable private var audioRecorder = AudioRecorderService.shared
    
    @State private var viewModel: SaveTaskViewModel
    
    @FocusState private var focused: Bool
    @State private var selection = AttributedTextSelection()
    @Environment(\.fontResolutionContext) private var fontResolutionContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @ScaledMetric(relativeTo: .body) private var checklistBulletSize: CGFloat = 12
    
    init(task: TaskItem? = nil, project: Project? = nil) {
        _viewModel = State(wrappedValue: SaveTaskViewModel(task: task, project: project))
    }
    
    var body: some View {
        ScreenBackground {
            ScrollViewReader { proxy in
                List {
                    if viewModel.tags.isEmpty == false {
                        FlowLayout(spacing: 16) {
                            ForEach(viewModel.tags) { tag in
                                Text(tag.label)
                                    .contrastAwareForeground(viewModel.color)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal)
                                    .background {
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(style: .init(lineWidth: 1))
                                            .fill(viewModel.color)
                                    }
                            }
                        }
                        .listRowInsets(.top, .zero)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                    
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Title")
                                .font(.title2)
                                .accessibilityAddTraits(.isHeader)
                            
                            ColorPicker("", selection: $viewModel.color)
                                .accessibilityLabel("Task Color")
                        }
                        
                        TextField("Something Important", text: $viewModel.title)
                            .focused($focused)
                            .accessibilityLabel("Title")
                            .accessibilityInputLabels(["Title", "Something Important"])
                            .textInputAutocapitalization(.words)
                            .font(.body)
                            .padding()
                            .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                        
                        if viewModel.isInProjectMode == false {
                            if subscriptionService.isPremium {
                                DatePicker("Due Date", selection: $viewModel.dueDate)
                                    .font(.body)
                                    .datePickerStyle(.compact)
                            } else {
                                DatePicker("Due Time", selection: $viewModel.dueDate, displayedComponents: .hourAndMinute)
                                    .font(.body)
                                    .datePickerStyle(.compact)
                            }
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    VStack(alignment: .leading) {
                        Text("Notes")
                            .font(.title2)
                            .accessibilityAddTraits(.isHeader)
                        
                        notesFormattingToolbar
                        
                        TextEditor(text: $viewModel.notes, selection: $selection)
                            .focused($focused)
                            .accessibilityLabel("Notes")
                            .frame(minHeight: 120)
                            .font(.body)
                            .textEditorStyle(.plain)
                            .padding()
                            .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                        
                        if viewModel.isInProjectMode == false {
                            VStack(alignment: .leading) {
                                Toggle(isOn: $viewModel.notify) {
                                    Label {
                                        Text("Notify Me")
                                            .foregroundStyle(.blue)
                                    } icon: {
                                        Image(systemName: viewModel.notify ? "bell.fill" : "bell")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 16, height: 16)
                                            .contentTransition(.symbolEffect(.replace))
                                    }
                                }
                                .toggleStyle(.button)
                                .tint(.blue)
                                .disabled(viewModel.canNotify == false)
                                .opacity(viewModel.canNotify == false ? 0.5 : 1)
                                
                                Toggle(isOn: $viewModel.addToCalendar) {
                                    Label {
                                        Text("Add to Calendar")
                                    } icon: {
                                        Image(systemName: viewModel.addToCalendar ? "calendar.badge.checkmark" : "calendar")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 16, height: 16)
                                            .contentTransition(.symbolEffect(.replace))
                                    }
                                    .foregroundStyle(.red.opacity(0.75))
                                }
                                .toggleStyle(.button)
                                .tint(.red.opacity(0.75))
                                
                                if viewModel.addToCalendar {
                                    Picker("Duration", selection: $viewModel.eventDuration) {
                                        Text("30 min").tag(0.5)
                                        Text("1 hour").tag(1.0)
                                        Text("2 hours").tag(2.0)
                                    }
                                    .pickerStyle(.segmented)
                                    .transition(.blurReplace)
                                    .padding(.top)
                                }
                            }
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    audioSection
                    
                    GeometryReader { proxy in
                        let minY = proxy.frame(in: .global).minY - 48
                        
                        attachmentsOptions
                            .onChange(of: minY) { _, newValue in
                                withAnimation(.smooth) {
                                    viewModel.showAttachmentsAtTop = newValue < 0
                                }
                            }
                    }
                    .frame(height: 48)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    
                    
                    if viewModel.images.isEmpty == false {
                        imagesSection
                    }
                    
                    if viewModel.drawingData != nil {
                        drawingSection
                    }
                    
                    if viewModel.documents.isEmpty == false {
                        documentsSection
                    }
                    
                    if viewModel.isInProjectMode {
                        dependenciesSection
                    }
                    
                    VStack(alignment: .leading) {
                        HStack(alignment: .bottom) {
                            Text("Checklist")
                                .font(.title2)
                                .accessibilityAddTraits(.isHeader)
                            
                            if subscriptionService.isPremium == false {
                                Text("**\(viewModel.checklist.count)**/5")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .monospaced()
                            }
                            
                            if subscriptionService.isPremium && AIChecklistService.shared.isAvailable {
                                Button {
                                    viewModel.generateChecklist(isPremium: subscriptionService.isPremium)
                                } label: {
                                    if viewModel.isGeneratingChecklist {
                                        ProgressView()
                                            .controlSize(.small)
                                    } else {
                                        Image(systemName: "sparkles")
                                    }
                                }
                                .buttonBorderShape(.circle)
                                .buttonStyle(.glass)
                                .controlSize(.small)
                                .accessibilityLabel("Generate Checklist")
                                .disabled(viewModel.title.trimmingCharacters(in: .whitespacesAndNewlines).count < 3 || viewModel.isGeneratingChecklist)
                            }
                        }
                        
                        HStack(alignment: .center, spacing: 8) {
                            TextField("A helpful step for the task", text: $viewModel.checklistTitle)
                                .focused($focused)
                                .font(.body)
                                .padding(16)
                                .background(Color(.systemGray2), in: .rect(cornerRadius: 12).stroke(style: .init()))
                            
                            Button(viewModel.editingChecklistItem != nil ? "Update Item" : "Add Item",
                                   systemImage: "checkmark") {
                                if viewModel.editingChecklistItem != nil {
                                    viewModel.updateChecklistItem()
                                } else {
                                    viewModel.insertChecklistItem()
                                }
                            }
                            .labelStyle(.iconOnly)
                            .buttonBorderShape(.circle)
                            .buttonStyle(.glass)
                            .controlSize(.large)
                            .tint(.green)
                            .disabled(viewModel.checklistTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .disabled(viewModel.hasReachedChecklistLimit(isPremium: subscriptionService.isPremium))
                        
                        if viewModel.checklist.isEmpty == false {
                            ProgressView(value: viewModel.completedChecklistItems, total: viewModel.totalChecklistItems)
                                .animation(.snappy, value: viewModel.completedChecklistItems)
                                .tint(.green)
                                .accessibilityLabel("Checklist")
                                .accessibilityValue("\(Int(viewModel.completedChecklistItems)) of \(Int(viewModel.totalChecklistItems)) completed")
                                .padding([.trailing, .top], 8)
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .id("checklist-input")
                    
                    ForEach(viewModel.sortedChecklist) { item in
                        Button {
                            viewModel.selectChecklistItem(item)
                            if viewModel.editingChecklistItem != nil {
                                proxy.scrollTo("checklist-input", anchor: .top)
                            }
                        } label: {
                            HStack(alignment: .center, spacing: 16) {
                                Image(systemName: item.completed ? "circle.fill" : "circle")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: checklistBulletSize)
                                    .contentTransition(.symbolEffect(.replace))
                                    .foregroundStyle(item.completed ? .green : .primary)
                                    .accessibilityHidden(true)
                                
                                Text(item.title)
                                    .strikethrough(item.completed)
                                
                                Spacer()
                            }
                            .swipeActions(edge: .leading) {
                                Button(item.completed ? "Mark Incomplete" : "Mark Complete",
                                       systemImage: item.completed ? "xmark" : "checkmark") {
                                    viewModel.toggleChecklistItemCompleted(checklistItem: item)
                                }
                                .tint(item.completed ? .orange : .green)
                            }
                            .contentShape(.rect)
                            .scaleEffect(viewModel.editingChecklistItem?.id == item.id ? 0.9 : 1.0)
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(item.completed ? Text("Completed") : Text("Not completed"))
                        .accessibilityHint("Edits the item")
                        .accessibilityAction(named: "Move Up") {
                            let sorted = viewModel.sortedChecklist
                            guard let index = sorted.firstIndex(where: { $0.id == item.id }), index > 0 else { return }
                            viewModel.reorderChecklistItems(from: IndexSet(integer: index), to: index - 1)
                        }
                        .accessibilityAction(named: "Move Down") {
                            let sorted = viewModel.sortedChecklist
                            guard let index = sorted.firstIndex(where: { $0.id == item.id }), index < sorted.count - 1 else { return }
                            viewModel.reorderChecklistItems(from: IndexSet(integer: index), to: index + 2)
                        }
                    }
                    .onMove(perform: viewModel.reorderChecklistItems)
                    .onDelete(perform: viewModel.deleteChecklistItems)
                    .listRowBackground(Color.clear)
                    
                    Button {
                        viewModel.save(context: modelContext, dismiss: dismiss)
                    } label: {
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text("Save Task")
                                .frame(maxWidth: .infinity, alignment: .center)
                                .contentShape(.rect)
                        }
                    }
                    .buttonStyle(.glass)
                    .tint(.green)
                    .disabled(viewModel.isFormValid == false)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .padding(.top)
                }
                .listStyle(.plain)
                .scrollIndicators(.hidden)
            }
        }
        .onChange(of: viewModel.dueDate) {
            viewModel.handleDueDateChange()
        }
        .fullScreenCover(isPresented: $viewModel.showDrawingCanvas) {
            DrawingSheet(drawingData: $viewModel.drawingData)
        }
        .sheet(isPresented: $viewModel.showTagsSheet) {
            TagsSheet(
                canAddNewTag: true,
                initialTags: viewModel.tags,
                onSelected: { viewModel.tags = $0 }
            )
        }
        .sheet(isPresented: $viewModel.showDependenciesPicker) {
            if let project = viewModel.project {
                DependencyPickerSheet(
                    project: project,
                    currentTask: viewModel.task,
                    selected: $viewModel.dependsOn
                )
            }
        }
        .fileImporter(
            isPresented: $viewModel.showDocumentPicker,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: true
        ) { result in
            viewModel.handleImportedDocuments(result)
        }
        .toolbar {
            if viewModel.showAttachmentsAtTop {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    MultiImagePickerToolbarItem(images: viewModel.images) { viewModel.images = $0 }
                        .tint(viewModel.images.isEmpty == false ? Color.accentColor : nil)
                        .animation(.smooth, value: viewModel.images)
                    
                    Button {
                        viewModel.showDrawingCanvas = true
                    } label: {
                        Label("Show canvas", systemImage: "lasso")
                            .labelStyle(.iconOnly)
                    }
                    .tint(viewModel.drawingData != nil ? Color.accentColor : nil)
                    .animation(.smooth, value: viewModel.drawingData)
                    
                    Button {
                        viewModel.showDocumentPicker = true
                    } label: {
                        Label("Attach documents", systemImage: "document")
                            .labelStyle(.iconOnly)
                    }
                    .tint(viewModel.documents.isEmpty == false ? Color.accentColor : nil)
                    .animation(.smooth, value: viewModel.documents)
                }
            }
            
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.showTagsSheet = true
                } label: {
                    Label("Select Tags", systemImage: "tag")
                }
                .tint(viewModel.tags.isEmpty ? nil : .green)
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
        .navigationTitle(viewModel.isEditing ? "Update Task" : "Create Task")
        .disabled(viewModel.isSaving)
        .onAppear { viewModel.applyDefaultColor(for: colorScheme) }
        .onChange(of: colorScheme, { old, newValue in
            if old != newValue {
                viewModel.applyDefaultColor(for: newValue)
            }
        })
        .onDisappear {
            if audioRecorder.isRecording {
                audioRecorder.cancel()
            }
        }
    }
    
    // MARK: Notes formatting toolbar
    
    private var notesFormattingToolbar: some View {
        HStack(spacing: 12) {
            Toggle("Bold", systemImage: "bold", isOn: Binding(
                get: {
                    let font = selection.typingAttributes(in: viewModel.notes).font
                    return (font ?? .default).resolve(in: fontResolutionContext).isBold
                },
                set: { isBold in
                    viewModel.notes.transformAttributes(in: &selection) {
                        $0.font = ($0.font ?? .default).bold(isBold)
                    }
                }
            ))
            .toggleStyle(.button)
            .labelStyle(.iconOnly)
            .controlSize(.regular)
            
            Toggle("Italic", systemImage: "italic", isOn: Binding(
                get: {
                    let font = selection.typingAttributes(in: viewModel.notes).font
                    return (font ?? .default).resolve(in: fontResolutionContext).isItalic
                },
                set: { isItalic in
                    viewModel.notes.transformAttributes(in: &selection) {
                        $0.font = ($0.font ?? .default).italic(isItalic)
                    }
                }
            ))
            .toggleStyle(.button)
            .labelStyle(.iconOnly)
            .controlSize(.regular)
            
            Toggle("Underline", systemImage: "underline", isOn: Binding(
                get: {
                    let style = selection.typingAttributes(in: viewModel.notes).underlineStyle
                    return style != nil
                },
                set: { isUnderlined in
                    viewModel.notes.transformAttributes(in: &selection) {
                        $0.underlineStyle = isUnderlined ? .single : nil
                    }
                }
            ))
            .toggleStyle(.button)
            .labelStyle(.iconOnly)
            .controlSize(.regular)
            
            Toggle("Strikethrough", systemImage: "strikethrough", isOn: Binding(
                get: {
                    let style = selection.typingAttributes(in: viewModel.notes).strikethroughStyle
                    return style != nil
                },
                set: { isStrikethrough in
                    viewModel.notes.transformAttributes(in: &selection) {
                        $0.strikethroughStyle = isStrikethrough ? .single : nil
                    }
                }
            ))
            .toggleStyle(.button)
            .labelStyle(.iconOnly)
            .controlSize(.regular)
        }
        .toggleStyle(.button)
        .buttonBorderShape(.circle)
        .buttonStyle(.glass)
        .controlSize(.small)
    }
    
    // MARK: Attachments options
    
    private var attachmentsOptions: some View {
        HStack {
            MultiImagePickerCircularButton(images: viewModel.images) { viewModel.images = $0 }
                .tint(viewModel.images.isEmpty == false ? Color.accentColor : nil)
                .animation(.smooth, value: viewModel.images)
            
            Divider()
                .frame(height: 24)
                .background(Color.primary)
            
            Button {
                viewModel.showDrawingCanvas = true
            } label: {
                Label("Show canvas", systemImage: "lasso")
                    .labelStyle(.iconOnly)
            }
            .tint(viewModel.drawingData != nil ? Color.accentColor : nil)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            .buttonStyle(.glass)
            .animation(.smooth, value: viewModel.drawingData)
            
            Divider()
                .frame(height: 24)
                .background(Color.primary)
            
            Button {
                viewModel.showDocumentPicker = true
            } label: {
                Label("Attach documents", systemImage: "document")
                    .labelStyle(.iconOnly)
            }
            .tint(viewModel.documents.isEmpty == false ? Color.accentColor : nil)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            .buttonStyle(.glass)
            .animation(.smooth, value: viewModel.documents)
            
            Spacer()
        }
    }
    
    // MARK: Images section
    
    private var imagesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Images")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            
            if subscriptionService.isPremium == false {
                NavigationLink(value: Route.settings) {
                    Text("Unlock with Premium access")
                        .foregroundStyle(.secondary)
                }
            } else {
                imageGrid
            }
        }
        .animation(.snappy, value: viewModel.images.count)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
    
    @ViewBuilder
    private var imageGrid: some View {
        if viewModel.images.isEmpty == false {
            let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 2)
            
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Array(viewModel.images.enumerated()), id: \.offset) { index, data in
                    imageGridItem(index: index, data: data)
                }
            }
        }
    }
    
    private func imageGridItem(index: Int, data: Data) -> some View {
        ZStack(alignment: .topTrailing) {
            ImagePreview(data: data, maxHeight: horizontalSizeClass == .regular ? 150 : 100)
                .accessibilityLabel("Image \(index + 1) of \(viewModel.images.count)")
            
            Button("Remove Image", systemImage: "xmark.circle") {
                viewModel.removeImage(at: index)
            }
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(.red)
            .background(Circle().fill(Color(.systemGray6)).padding(3))
            .shadow(radius: 2)
            .contentShape(.circle)
            .buttonStyle(.plain)
            .offset(x: 6, y: -6)
        }
    }
    
    // MARK: Drawing section
    
    private var drawingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Drawing")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            
            if let data = viewModel.drawingData, let drawing = try? PKDrawing(data: data) {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: drawing.image(from: drawing.bounds, scale: 2.0))
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 400)
                        .padding()
                        .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                        .accessibilityLabel("Drawing")
                    
                    Button("Remove Drawing", systemImage: "xmark.circle") {
                        viewModel.clearDrawing()
                    }
                    .labelStyle(.iconOnly)
                    .font(.title3)
                    .foregroundStyle(.red)
                    .background(Circle().fill(Color(.systemGray6)).padding(3))
                    .shadow(radius: 2)
                    .contentShape(.circle)
                    .buttonStyle(.plain)
                    .offset(x: 6, y: -6)
                }
            }
        }
        .animation(.snappy, value: viewModel.drawingData)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
    
    // MARK: Audio section
    
    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Audio Note")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            
            if let data = viewModel.audioRecording {
                AudioPlayerView(
                    data: data,
                    duration: viewModel.audioDuration,
                    onDeleteAudio: viewModel.clearAudioRecording
                )
            } else if audioRecorder.isRecording {
                HStack(spacing: 12) {
                    Image(systemName: "circle.fill")
                        .foregroundStyle(.red)
                        .symbolEffect(.pulse, isActive: reduceMotion == false)
                        .accessibilityHidden(true)
                    
                    Text(recordingTime(audioRecorder.currentDuration))
                        .font(.callout.monospacedDigit())
                        .accessibilityLabel("Recording")
                        .accessibilityValue(recordingTime(audioRecorder.currentDuration))
                        .accessibilityAddTraits(.updatesFrequently)
                    
                    Spacer()
                    
                    Button("Stop", systemImage: "stop.fill") {
                        if let result = audioRecorder.stop() {
                            viewModel.setAudioRecording(result.data, duration: result.duration)
                        }
                    }
                    .foregroundStyle(.red)
                    .buttonStyle(.glass)
                    .tint(.red)
                }
                .padding()
                .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
            } else {
                Button {
                    Task { await audioRecorder.start() }
                } label: {
                    Label("Record Audio Note", systemImage: "mic.fill")
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.glass)
            }
        }
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
    
    private func recordingTime(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
    
    // MARK: Documents section
    
    private var documentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Documents")
                .font(.title2)
                .accessibilityAddTraits(.isHeader)
            
            if subscriptionService.isPremium == false {
                NavigationLink(value: Route.settings) {
                    Text("Unlock with Premium access")
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(Array(viewModel.documentNames.enumerated()), id: \.offset) { index, name in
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
                        
                        Button("Remove Document", systemImage: "xmark.circle") {
                            viewModel.removeDocument(at: index)
                        }
                        .labelStyle(.iconOnly)
                        .font(.body)
                        .foregroundStyle(.red)
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                }
            }
        }
        .animation(.snappy, value: viewModel.documentNames.count)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
    
    // MARK: Dependencies section
    
    private var dependenciesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Depends On")
                    .font(.title2)
                    .accessibilityAddTraits(.isHeader)
                
                Spacer()
                
                Button("Select Dependencies", systemImage: "link") {
                    viewModel.showDependenciesPicker = true
                }
                .labelStyle(.iconOnly)
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)
                .controlSize(.small)
            }
            
            if viewModel.dependsOn.isEmpty {
                Text("No dependencies selected.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.sortedDependencies) { dependency in
                    HStack(spacing: 12) {
                        Image(systemName: dependency.completed ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(dependency.completed ? .green : .primary)
                            .accessibilityHidden(true)
                        
                        Text(dependency.title)
                            .strikethrough(dependency.completed)
                            .lineLimit(1)
                            .accessibilityValue(dependency.completed ? Text("Completed") : Text("Not completed"))
                        
                        Spacer()
                        
                        Button("Remove Dependency", systemImage: "xmark.circle") {
                            viewModel.removeDependency(dependency)
                        }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.red)
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Color(.systemGray6), in: .rect(cornerRadius: 12))
                }
            }
        }
        .animation(.snappy, value: viewModel.dependsOn.map(\.id))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }
}

// MARK: - Dependency Picker Sheet

private struct DependencyPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    let project: Project
    let currentTask: TaskItem?
    @Binding var selected: [TaskItem]
    
    private var availableTasks: [TaskItem] {
        project.sortedTasks.filter { candidate in
            if let currentTask, candidate.id == currentTask.id { return false }
            if let currentTask,
               candidate.notNullDependsOn.contains(where: { $0.id == currentTask.id }) {
                return false
            }
            return true
        }
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if availableTasks.isEmpty {
                    ContentUnavailableView {
                        Label("No tasks available", systemImage: "link")
                    } description: {
                        Text("Add more tasks to this project to set up dependencies.")
                            .multilineTextAlignment(.center)
                    }
                } else {
                    List(availableTasks) { task in
                        Button {
                            toggle(task)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: isSelected(task) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isSelected(task) ? .green : .primary)
                                    .accessibilityHidden(true)
                                
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(task.title)
                                        .font(.headline)
                                        .strikethrough(task.completed)
                                    
                                    if task.completed {
                                        Text("Completed")
                                            .font(.subheadline)
                                            .contrastAwareForeground(.green)
                                    }
                                }
                                
                                Spacer()
                            }
                            .padding(.vertical, 8)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected(task) ? .isSelected : [])
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Select Dependencies")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
    
    private func isSelected(_ task: TaskItem) -> Bool {
        selected.contains(where: { $0.id == task.id })
    }
    
    private func toggle(_ task: TaskItem) {
        if let index = selected.firstIndex(where: { $0.id == task.id }) {
            selected.remove(at: index)
        } else {
            selected.append(task)
        }
    }
}

#Preview {
    SaveTaskScreen()
}
