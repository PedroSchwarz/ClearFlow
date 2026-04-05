//
//  HomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 01/04/26.
//

import SwiftUI
import SwiftData

enum Route: Hashable {
    case saveTask(task: TaskItem?)
    case task(task: TaskItem)
    case settings
}

struct HomeScreen: View {
    @Environment(\.modelContext) private var modelContext
    
    @Bindable private var subscriptionService = SubscriptionsService.shared
    
    @Query(sort: \TaskItem.dueDate, order: .forward) private var tasks: [TaskItem]
    
    @State private var path = NavigationPath()
    
    @State private var selectedDate: Date = .now
    
    @State private var showScrollToTop: Bool = false
    
    @State private var search: String = ""
    
    private var selectedDateTasks: [TaskItem] {
        return tasks.filter { Calendar.current.isDate($0.dueDate, inSameDayAs: selectedDate) }
    }
    
    private var filteredTasks: [TaskItem] {
        if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return selectedDateTasks
        }
        
        return selectedDateTasks.filter { $0.title.contains(search) }
    }
    
    private var completedTasksCount: Int {
        return selectedDateTasks.filter(\.completed).count
    }
    
    private var totalTasksCount: Int {
        return selectedDateTasks.count
    }
    
    private var selectedDateString: String {
        return DateFormatter.localizedString(from: selectedDate, dateStyle: .medium, timeStyle: .none)
    }
    
    private var tasksPerDay: [Date: [TaskItem]] {
        let calendar = Calendar.current
        
        return Dictionary(
            grouping: tasks,
            by: { calendar.startOfDay(for: $0.dueDate) }
        ).mapValues { $0 }
    }
    
    private var isSelectedDateSameAsNow: Bool {
        Calendar.current.isDate(selectedDate, inSameDayAs: .now)
    }
    
    private var allClearTitle: String {
        if isSelectedDateSameAsNow {
            return "today"
        } else {
            return selectedDateString
        }
    }
    
    private var title: String {
        if isSelectedDateSameAsNow {
            return "Tasks for Today"
        } else {
            return "Tasks for \(selectedDateString)"
        }
    }
    
    private var hasReachedTasksLimitsForToday: Bool {
        subscriptionService.isPremium == false && selectedDateTasks.count >= 5
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ScreenBackground {
                Group {
                    if tasks.isEmpty {
                        ContentUnavailableView {
                            Label("All clear for today", systemImage: "checkmark.circle")
                        } description: {
                            Text("You have no tasks scheduled.\nTake a moment to relax or plan ahead.")
                                .multilineTextAlignment(.center)
                        } actions: {
                            Button {
                                path.append(Route.saveTask(task: nil))
                            } label: {
                                Label("Add Task", systemImage: "plus")
                            }
                            .buttonStyle(.glass)
                        }
                        .padding()
                    } else {
                        ScrollViewReader { scroll in
                            ZStack(alignment: .bottomTrailing) {
                                List {
                                    if subscriptionService.isPremium {
                                        CalendarPageView(selectedDate: selectedDate, tasksPerDay: tasksPerDay) { selectedDate = $0 }
                                            .sensoryFeedback(.impact, trigger: selectedDate)
                                            .frame(height: 100)
                                            .listRowSeparator(.hidden)
                                            .listRowBackground(Color.clear)
                                            .listRowInsets([.leading, .trailing, .bottom], .zero)
                                            .id("calendar-page")
                                            .onAppear { showScrollToTop = false }
                                            .onDisappear { showScrollToTop = true }
                                    }
                                    
                                    if selectedDateTasks.isEmpty {
                                        ContentUnavailableView {
                                            Label("All clear for \(allClearTitle)", systemImage: "checkmark.circle")
                                        } description: {
                                            Text("You have no tasks scheduled.\nTake a moment to relax or plan ahead.")
                                                .multilineTextAlignment(.center)
                                        }
                                        .listRowSeparator(.hidden)
                                        .listRowBackground(Color.clear)
                                        .transition(.opacity)
                                        .animation(.bouncy, value: selectedDate)
                                        .padding(.top, 32)
                                    } else {
                                        if hasReachedTasksLimitsForToday {
                                            NavigationLink(value: Route.settings, label: {
                                                Text("Unlock unlimited tasks—past, present, and future—and more with a Premium subscription.")
                                                    .foregroundStyle(.secondary)
                                            })
                                            .listRowSeparator(.hidden)
                                            .listRowBackground(Color.clear)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack(alignment: .bottom) {
                                                Text("Current Progress")
                                                    .font(.title3.bold())
                                                
                                                Spacer()
                                                
                                                if subscriptionService.isPremium == false {
                                                    Text("**\(selectedDateTasks.count)/5**")
                                                        .font(.callout)
                                                        .foregroundStyle(.secondary)
                                                        .monospaced()
                                                }
                                            }
                                            
                                            if completedTasksCount == tasks.count {
                                                Text("All tasks completed")
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                            } else {
                                                Text("**\(completedTasksCount)** of \(totalTasksCount) completed")
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        .listRowSeparator(.hidden)
                                        .listRowBackground(Color.clear)
                                        .transition(.opacity)
                                        .animation(.bouncy, value: selectedDate)
                                        
                                        ForEach(filteredTasks) { task in
                                            Button {
                                                path.append(Route.task(task: task))
                                            } label: {
                                                VStack(alignment: .leading) {
                                                    HStack(alignment: .top) {
                                                        Text(task.title)
                                                            .font(.headline)
                                                            .strikethrough(task.completed)
                                                        
                                                        Spacer(minLength: 32)
                                                        
                                                        Image(systemName: "circle.fill")
                                                            .foregroundStyle(task.color)
                                                    }
                                                    
                                                    if task.notes.isEmpty == false {
                                                        Text(task.notes)
                                                            .font(.subheadline)
                                                            .foregroundStyle(.secondary)
                                                            .lineLimit(2)
                                                    }
                                                    
                                                    HStack(spacing: 6) {
                                                        if task.completed {
                                                            Text("Completed")
                                                                .font(.system(size: 16))
                                                                .foregroundStyle(.green)
                                                        } else {
                                                            Text("Due time:")
                                                                .font(.system(size: 16))
                                                            
                                                            Text(task.dueDate, format: .dateTime.hour().minute())
                                                                .font(.system(size: 16).bold())
                                                        }
                                                        
                                                        Spacer(minLength: 32)
                                                        
                                                        if task.hasChecklistItems {
                                                            ProgressView(value: task.completedChecklistItems, total: task.totalChecklistItems)
                                                                .tint(.green)
                                                                .frame(width: 64)
                                                        }
                                                    }
                                                    .padding(.top, 4)
                                                }
                                                .swipeActions(edge: .leading) {
                                                    Button {
                                                        toggleCompleteTask(task: task)
                                                    } label: {
                                                        Image(systemName: task.completed ? "xmark" : "checkmark")
                                                    }
                                                    .tint(task.completed ? .orange : .green)
                                                    
                                                    Button {
                                                        path.append(Route.saveTask(task: task))
                                                    } label: {
                                                        Image(systemName: "pencil")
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
                                        .animation(.bouncy, value: selectedDate)
                                    }
                                }
                                .listStyle(.plain)
                                .scrollIndicators(.hidden)
                                .transition(.opacity)
                                .animation(.bouncy, value: selectedDate)
                                
                                if subscriptionService.isPremium {
                                    Button {
                                        withAnimation {
                                            scroll.scrollTo("calendar-page", anchor: .top)
                                        }
                                    } label: {
                                        Image(systemName: "chevron.up")
                                    }
                                    .controlSize(.large)
                                    .buttonBorderShape(.circle)
                                    .buttonStyle(.glass)
                                    .scaleEffect(showScrollToTop ? 1 : 0)
                                    .animation(.smooth, value: showScrollToTop)
                                }
                            }
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        path.append(Route.settings)
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                
                ToolbarItem {
                    Button {
                        path.append(Route.saveTask(task: nil))
                    } label: {
                        Image(systemName: "plus")
                    }
                    .disabled(hasReachedTasksLimitsForToday)
                }
            }
            .if(subscriptionService.isPremium) {
                $0
                    .searchable(text: $search, prompt: "Search task by key...")
                    .searchToolbarBehavior(.minimize)
            }
            .navigationTitle(title)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .saveTask(let task):
                    SaveTaskScreen(task: task)
                case .task(let task):
                    TaskScreen(task: task) {
                        path.append(Route.saveTask(task: task))
                    }
                case .settings:
                    SettingsScreen()
                }
            }
        }
    }
    
    // MARK: Toggle Complete Task
    
    private func toggleCompleteTask(task: TaskItem) {
        withAnimation {
            task.completed.toggle()
            if task.completed {
                task.completedAt = .now
                NotificationService.shared.cancelTaskReminder(for: task)
            } else {
                task.completedAt = nil
                Task {
                    await NotificationService.shared.scheduleTaskReminder(for: task)
                }
            }
        }
        
        do {
            try modelContext.save()
        } catch {
            print("Error while toggling complete for task: \(error)")
        }
    }
    
    // MARK: Delete task
    
    private func deleteTask(for offsets: IndexSet) {
        for index in offsets {
            let task = filteredTasks[index]
            NotificationService.shared.cancelTaskReminder(for: task)
            
            withAnimation {
                modelContext.delete(task)
            }
            
            do {
                try modelContext.save()
            } catch {
                print("Error while deleting task at index \(index): \(error)")
            }
        }
    }
}

#Preview {
    HomeScreen()
}
