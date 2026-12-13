//
//  CalendarPageView.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 03/04/26.
//

import SwiftUI

// MARK: - Week Model

struct Week: Identifiable {
    let id: UUID = .init()
    let offset: Int
    let days: [Date]
    
    static func days(for weekOffset: Int) -> [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Find the most recent Monday (weekday 2) relative to today,
        // independent of the calendar's firstWeekday setting.
        let weekday = calendar.component(.weekday, from: today)
        // daysFromMonday: Sunday(1)->6, Monday(2)->0, Tuesday(3)->1, …, Saturday(7)->5
        let daysFromMonday = (weekday - 2 + 7) % 7
        guard let monday = calendar.date(byAdding: .day, value: -daysFromMonday, to: today) else { return [] }
        guard let targetMonday = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: monday) else { return [] }
        
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: targetMonday) }
    }
}

// MARK: - ViewModel

@MainActor
@Observable
final class CalendarPageViewModel {
    private(set) var weeks: [Week] = []
    var currentWeekID: UUID? = nil
    
    private var minOffset: Int = -2
    private var maxOffset: Int = 2
    
    var firstDayMonth: Date {
        weeks.first(where: { $0.id == currentWeekID })?.days.first ?? .now
    }
    
    var lastDayMonth: Date? {
        let date = weeks.first(where: { $0.id == currentWeekID })?.days.last ?? .now
        let lastMonth = Calendar.current.component(.month, from: date)
        let firstMonth = Calendar.current.component(.month, from: firstDayMonth)
        if lastMonth == firstMonth { return nil }
        return date
    }
    
    init() {
        loadInitialWeeks()
    }
    
    private func loadInitialWeeks() {
        weeks = (-2...2).map { Week(offset: $0, days: Week.days(for: $0)) }
        currentWeekID = weeks.first(where: { $0.offset == 0 })!.id
    }
    
    func didLand(on weekID: UUID) {
        currentWeekID = weekID
        guard let index = weeks.firstIndex(where: { $0.id == weekID }) else { return }

        if index < 2 {
            let needed = 2 - index
            for _ in 0..<needed {
                let newOffset = minOffset - 1
                weeks.insert(Week(offset: newOffset, days: Week.days(for: newOffset)), at: 0)
                minOffset = newOffset
            }
        }

        let ahead = (weeks.count - 1) - index
        if ahead < 2 {
            let needed = 2 - ahead
            for _ in 0..<needed {
                let newOffset = maxOffset + 1
                weeks.append(Week(offset: newOffset, days: Week.days(for: newOffset)))
                maxOffset = newOffset
            }
        }
    }

    func scrollTo(date: Date) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let target = calendar.startOfDay(for: date)

        let todayWeekday = calendar.component(.weekday, from: today)
        let daysFromMondayToday = (todayWeekday - 2 + 7) % 7
        guard let todayMonday = calendar.date(byAdding: .day, value: -daysFromMondayToday, to: today) else { return }

        let targetWeekday = calendar.component(.weekday, from: target)
        let daysFromMondayTarget = (targetWeekday - 2 + 7) % 7
        guard let targetMonday = calendar.date(byAdding: .day, value: -daysFromMondayTarget, to: target) else { return }

        guard let dayDiff = calendar.dateComponents([.day], from: todayMonday, to: targetMonday).day else { return }
        let weekDiff = dayDiff / 7

        let desiredMax = weekDiff + 2
        if desiredMax > maxOffset {
            for offset in (maxOffset + 1)...desiredMax {
                weeks.append(Week(offset: offset, days: Week.days(for: offset)))
            }
            maxOffset = desiredMax
        }

        let desiredMin = weekDiff - 2
        if desiredMin < minOffset {
            for offset in stride(from: minOffset - 1, through: desiredMin, by: -1) {
                weeks.insert(Week(offset: offset, days: Week.days(for: offset)), at: 0)
            }
            minOffset = desiredMin
        }

        guard let week = weeks.first(where: { $0.offset == weekDiff }), week.id != currentWeekID else { return }
        currentWeekID = week.id
    }
}

// MARK: - Root View

public struct CalendarPageView: View {
    let selectedDate: Date
    let tasksPerDay: [Date: [TaskItem]]
    let onDayTap: ((Date) -> Void)?
    
    @State private var viewModel = CalendarPageViewModel()
    
    public var body: some View {
        GeometryReader { geo in
            let pageWidth = geo.size.width
            
            VStack(alignment: .leading, spacing: .zero) {
                HStack {
                    Text(viewModel.firstDayMonth, format: .dateTime.month().year())
                    
                    if let lastDayMonth = viewModel.lastDayMonth {
                        Text("-")
                        
                        Text(lastDayMonth, format: .dateTime.month().year())
                    }
                }
                .font(.title2)
                .padding(.horizontal)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                
                ScrollView(.horizontal) {
                    LazyHStack(spacing: .zero) {
                        ForEach(viewModel.weeks) { week in
                            WeekRowView(week: week, selectedDate: selectedDate, tasksPerDay: tasksPerDay, onDayTap: onDayTap)
                                .frame(width: pageWidth)
                                .id(week.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $viewModel.currentWeekID)
                .onChange(of: viewModel.currentWeekID) { _, newID in
                    guard let newID else { return }
                    viewModel.didLand(on: newID)
                }
                .onChange(of: selectedDate) { _, newDate in
                    viewModel.scrollTo(date: newDate)
                }
            }
        }
    }
}

// MARK: - Week Row

private struct WeekRowView: View {
    let week: Week
    let selectedDate: Date
    let tasksPerDay: [Date: [TaskItem]]
    var onDayTap: ((Date) -> Void)?
    
    private let calendar = Calendar.current
    
    private func countColor(for date: Date) -> Color {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: .now)
        
        // Only style past days
        guard day < today else {
            return .primary
        }
        
        let tasks = tasksPerDay[date, default: []]
        
        // No tasks → neutral (important UX decision)
        guard !tasks.isEmpty else {
            return .secondary.opacity(0.4)
        }
        
        let completed = tasks.filter { $0.completed }.count
        let progress = Double(completed) / Double(tasks.count)
        
        switch progress {
        case 1.0:
            return .green
        case 0.66..<1.0:
            return .blue
        case 0.33..<0.66:
            return .orange
        default:
            return .red
        }
    }
    
    private func completedCount(for date: Date) -> Int? {
        guard calendar.startOfDay(for: date) < calendar.startOfDay(for: .now) else { return nil }
        return tasksPerDay[date, default: []].filter(\.completed).count
    }
    
    var body: some View {
        HStack {
            ForEach(Array(week.days.enumerated()), id: \.element) { index, date in
                DayCircleView(
                    date: date,
                    tasksCount: tasksPerDay[date, default: []].count,
                    completedTasksCount: completedCount(for: date),
                    countColor: countColor(for: date),
                    isToday: calendar.isDateInToday(date),
                    isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                    onDayTap: { onDayTap?(date) }
                )
                if index < week.days.count - 1 {
                    Spacer()
                }
            }
        }
        .padding(.horizontal, 8)
    }
}

// MARK: - Day Circle

struct DayCircleView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    
    let date: Date
    let tasksCount: Int
    /// Completed tasks of a past day; `nil` for today and future days, whose count has no completion color.
    var completedTasksCount: Int? = nil
    let countColor: Color
    let isToday: Bool
    let isSelected: Bool
    let onDayTap: () -> Void
    
    private var dayNumber: String {
        "\(Calendar.current.component(.day, from: date))"
    }
    
    private var circleSize: Double {
        horizontalSizeClass == .regular ? 36 : 25
    }
    
    private var indicatorSize: Double {
        horizontalSizeClass == .regular ? 10 : 8
    }
    
    private var accessibilityDateLabel: Text {
        let formatted = date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return isToday ? Text("Today, \(formatted)") : Text(formatted)
    }
    
    private var accessibilityTasksValue: Text {
        if tasksCount == 0 { return Text("No tasks") }
        if let completedTasksCount { return Text("\(completedTasksCount) of \(tasksCount) completed") }
        return Text("\(tasksCount) tasks")
    }
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.app : Color.clear)
                    .frame(width: circleSize, height: circleSize)
                    .animation(.snappy, value: isSelected)
                
                Button {
                    onDayTap()
                } label: {
                    VStack {
                        Text(dayNumber)
                            .font(horizontalSizeClass == .regular ? .title3 : .headline)
                            .fontWeight(isSelected ? .semibold : .light)
                    }
                    .frame(width: circleSize, height: circleSize)
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)
                .accessibilityLabel(accessibilityDateLabel)
                .accessibilityValue(accessibilityTasksValue)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityShowsLargeContentViewer {
                    Text(dayNumber)
                }
                
                if isToday == false, tasksCount > 0 {
                    Group {
                        if differentiateWithoutColor, let completedTasksCount {
                            Text(verbatim: "\(completedTasksCount)/\(tasksCount)")
                        } else {
                            Text(tasksCount, format: .number)
                        }
                    }
                    .font(.caption)
                    .contrastAwareForeground(countColor)
                    .offset(y: circleSize + 4)
                    .accessibilityHidden(true)
                }
            }
            
            if isToday {
                Image(systemName: "circle.fill")
                    .resizable()
                    .frame(width: indicatorSize, height: indicatorSize)
                    .foregroundStyle(.app)
                    .accessibilityHidden(true)
            } else {
                Circle()
                    .fill(Color.clear)
                    .frame(width: indicatorSize, height: indicatorSize)
            }
        }
        // The day cells have a fixed size; larger text is offered through the Large Content Viewer.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 24) {
        CalendarPageView(selectedDate: .now, tasksPerDay: [:]) { date in
            print("Tapped: \(date)")
        }
        
        Divider()
        
        Text("Swipe left/right to navigate weeks")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
    .padding()
}
