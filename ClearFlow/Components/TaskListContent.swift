//
//  TaskListContent.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI
import SwiftData

struct TaskListContent: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @ScaledMetric(relativeTo: .callout) private var dueFontSize: CGFloat = 16
    @ScaledMetric(relativeTo: .title2) private var calendarTitleHeight: CGFloat = 26
    
    let tasks: [TaskItem]
    @Bindable var viewModel: HomeViewModel
    @Bindable var subscriptionService: SubscriptionsService
    let onRouteSelected: (Route) -> Void
    
    private var selectedDateTasks: [TaskItem] {
        viewModel.selectedDateTasks(from: tasks)
    }
    
    private var filteredTasks: [TaskItem] {
        viewModel.filteredTasks(from: tasks)
    }
    
    private var hasReachedTasksLimitsForToday: Bool {
        viewModel.hasReachedTasksLimit(from: tasks, isPremium: subscriptionService.isPremium)
    }
    
    var body: some View {
        ScrollViewReader { scroll in
            ZStack(alignment: .bottomTrailing) {
                List {
                    if subscriptionService.isPremium {
                        CalendarPageView(selectedDate: viewModel.selectedDate, tasksPerDay: viewModel.tasksPerDay(from: tasks)) { viewModel.selectDate($0) }
                            .sensoryFeedback(.impact, trigger: viewModel.selectedDate)
                            .frame(height: 100 + min(max(calendarTitleHeight - 26, 0), 10))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets([.leading, .trailing, .bottom], .zero)
                            .id("calendar-page")
                            .onAppear { viewModel.showScrollToTop = false }
                            .onDisappear { viewModel.showScrollToTop = true }
                    }
                    
                    HStack(spacing: .zero) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .bottom) {
                                Text("Current Progress")
                                    .font(.title3.bold())
                                    .accessibilityAddTraits(.isHeader)
                                
                                Spacer()
                                
                                if subscriptionService.isPremium == false {
                                    Text("**\(selectedDateTasks.count)/10**")
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                        .monospaced()
                                        .accessibilityLabel("\(selectedDateTasks.count) of 10 tasks used")
                                }
                            }
                            
                            if viewModel.completedTasksCount(from: tasks) == viewModel.totalTasksCount(from: tasks) {
                                Text("All tasks completed")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("**\(viewModel.completedTasksCount(from: tasks))** of \(viewModel.totalTasksCount(from: tasks)) completed")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        Spacer(minLength: 16)
                        
                        Button {
                            viewModel.showTagFilterSheet = true
                        } label: {
                            Label("Filter by Tags", systemImage: differentiateWithoutColor && viewModel.filterTags.isEmpty == false ? "tag.fill" : "tag")
                                .labelStyle(.iconOnly)
                                .frame(width: 24, height: 24)
                        }
                        .buttonBorderShape(.circle)
                        .buttonStyle(.glass)
                        .tint(viewModel.filterTags.isEmpty ? .primary : .green)
                        .accessibilityValue(viewModel.filterTags.isEmpty ? Text(verbatim: "") : Text("Filter active"))
                        
                        Button {
                            viewModel.showFullCalendarView = true
                        } label: {
                            Label("Full Calendar", systemImage: "calendar")
                                .labelStyle(.iconOnly)
                                .frame(width: 24, height: 24)
                        }
                        .buttonBorderShape(.circle)
                        .buttonStyle(.glass)
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .transition(.opacity)
                    .animation(.bouncy, value: viewModel.selectedDate)
                    
                    if selectedDateTasks.isEmpty == false {
                        if hasReachedTasksLimitsForToday {
                            Button {
                                onRouteSelected(.settings)
                            } label: {
                                Text("Unlock unlimited tasks—past, present, and future—and more with a Premium subscription.")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }
                        
                        ForEach(filteredTasks) { task in
                            Button {
                                onRouteSelected(.task(task: task))
                            } label: {
                                VStack(alignment: .leading) {
                                    HStack(alignment: .top) {
                                        Text(task.title)
                                            .font(.headline)
                                            .strikethrough(task.completed)
                                        
                                        Spacer(minLength: 32)
                                        
                                        if task.hasAttachments {
                                            Image(systemName: "paperclip")
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 16)
                                                .accessibilityLabel("Has attachments")
                                        }
                                        
                                        if task.hasAudioRecording {
                                            Image(systemName: "microphone.fill")
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 12)
                                                .accessibilityLabel("Has audio note")
                                        }
                                        
                                        Image(systemName: "circle.fill")
                                            .foregroundStyle(task.color)
                                            .shadow(radius: 2)
                                            .accessibilityHidden(true)
                                    }
                                    
                                    if task.notes.isEmpty == false {
                                        Text(task.attributedNotes)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }

                                    if task.notNullTags.isEmpty == false {
                                        FlowLayout(spacing: 6) {
                                            ForEach(task.notNullTags) { tag in
                                                Text(tag.label)
                                                    .contrastAwareForeground(task.color)
                                                    .font(.caption)
                                                    .lineLimit(1)
                                                    .padding(.vertical, 4)
                                                    .padding(.horizontal, 8)
                                                    .background {
                                                        RoundedRectangle(cornerRadius: 6)
                                                            .stroke(style: .init(lineWidth: 1))
                                                            .fill(task.color)
                                                    }
                                                
                                            }
                                        }
                                        .padding(.top, 2)
                                    }

                                    HStack(spacing: 6) {
                                        if task.completed {
                                            Text("Completed")
                                                .font(.system(size: dueFontSize))
                                                .contrastAwareForeground(.green)
                                        } else {
                                            Text("Due time:")
                                                .font(.system(size: dueFontSize))
                                            
                                            Text(task.dueDate, format: .dateTime.hour().minute())
                                                .font(.system(size: dueFontSize).bold())
                                                .contrastAwareForeground(task.isOverdue ? .red : .primary)
                                                .accessibilityLabel(task.isOverdue
                                                    ? Text("Overdue, \(task.dueDate, format: .dateTime.hour().minute())")
                                                    : Text(task.dueDate, format: .dateTime.hour().minute()))
                                            
                                            if task.isOverdue && differentiateWithoutColor {
                                                Image(systemName: "exclamationmark.circle.fill")
                                                    .font(.system(size: dueFontSize))
                                                    .contrastAwareForeground(.red)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                        
                                        Spacer(minLength: 32)
                                        
                                        if task.hasChecklistItems {
                                            ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                                                .tint(.green)
                                                .frame(width: 64)
                                                .accessibilityLabel("Checklist")
                                                .accessibilityValue("\(Int(task.completedChecklistItems)) of \(Int(task.totalChecklistItems)) completed")
                                        }
                                    }
                                    .padding(.top, 4)
                                }
                                .swipeActions(edge: .leading) {
                                    Button(task.completed ? "Mark Incomplete" : "Mark Complete",
                                           systemImage: task.completed ? "xmark" : "checkmark") {
                                        viewModel.toggleCompleteTask(task: task, context: modelContext)
                                    }
                                    .tint(task.completed ? .orange : .green)
                                    
                                    Button("Edit", systemImage: "pencil") {
                                        onRouteSelected(.saveTask(task: task))
                                    }
                                    .tint(.blue)
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: deleteTask(for:))
                        .listRowBackground(Color.clear)
                        .transition(.opacity)
                        .animation(.bouncy, value: viewModel.selectedDate)
                    }
                }
                .contentMargins(.bottom, 16)
                .listStyle(.plain)
                .scrollIndicators(.hidden)
                .transition(.opacity)
                .animation(.bouncy, value: viewModel.selectedDate)
                .overlay {
                    if selectedDateTasks.isEmpty {
                        ContentUnavailableView {
                            Label("All clear for \(viewModel.allClearTitle)", systemImage: "checkmark.circle")
                        } description: {
                            Text("You have no tasks scheduled.\nTake a moment to relax or plan ahead.")
                                .multilineTextAlignment(.center)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .transition(.opacity)
                        .animation(.bouncy, value: viewModel.selectedDate)
                    } else if filteredTasks.isEmpty {
                        ContentUnavailableView {
                            Label("No tasks found", systemImage: "tag.slash")
                        } description: {
                            Text("You have no tasks for the current tags and/or search term. Try removing some tags or clearing the search.")
                                .multilineTextAlignment(.center)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .transition(.opacity)
                        .animation(.bouncy, value: viewModel.filterTags)
                    }
                }
                
                if subscriptionService.isPremium {
                    Button {
                        withAnimation(reduceMotion ? nil : .default) {
                            scroll.scrollTo("calendar-page", anchor: .top)
                        }
                    } label: {
                        Image(systemName: "chevron.up")
                    }
                    .controlSize(.large)
                    .buttonBorderShape(.circle)
                    .buttonStyle(.glass)
                    .scaleEffect(viewModel.showScrollToTop ? 1 : 0)
                    .animation(reduceMotion ? nil : .smooth, value: viewModel.showScrollToTop)
                    .accessibilityLabel("Scroll to Top")
                    .accessibilityHidden(viewModel.showScrollToTop == false)
                }
            }
        }
        .sheet(isPresented: $viewModel.showTagFilterSheet) {
            TagsSheet(
                canAddNewTag: false,
                initialTags: viewModel.filterTags,
                onSelected: { viewModel.filterTags = $0 }
            )
            .presentationDetents([.medium, .large])
        }
        .if(horizontalSizeClass == .regular) {
            $0
            .sheet(isPresented: $viewModel.showFullCalendarView) {
                NavigationStack {
                    FullCalendarView(
                        selectedDate: viewModel.selectedDate,
                        tasksPerDay: viewModel.tasksPerDay(from: tasks)
                    ) { date in
                        viewModel.selectDate(date)
                        viewModel.showFullCalendarView = false
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { viewModel.showFullCalendarView = false }
                        }
                    }
                    .navigationTitle("Full Calendar")
                }
            }
        }
        .if(horizontalSizeClass == .compact) {
            $0
            .fullScreenCover(isPresented: $viewModel.showFullCalendarView) {
                NavigationStack {
                    FullCalendarView(
                        selectedDate: viewModel.selectedDate,
                        tasksPerDay: viewModel.tasksPerDay(from: tasks)
                    ) { date in
                        viewModel.selectDate(date)
                        viewModel.showFullCalendarView = false
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { viewModel.showFullCalendarView = false }
                        }
                    }
                    .navigationTitle("Full Calendar")
                }
            }
        }
    }
    
    // MARK: Delete task
    
    private func deleteTask(for offsets: IndexSet) {
        for index in offsets {
            let task = filteredTasks[index]
            viewModel.deleteTask(task: task, context: modelContext)
        }
    }
}

#Preview {
    TaskListContent(
        tasks: [],
        viewModel: HomeViewModel(),
        subscriptionService: .shared,
        onRouteSelected: { _ in }
    )
}
