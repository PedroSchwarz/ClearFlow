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
        let today = Date()
        
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)
        components.weekday = 2 // Monday
        guard let monday = calendar.date(from: components) else { return [] }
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
}

// MARK: - Root View

public struct CalendarPageView: View {
    
    public var selectedDate: Date
    public var onDayTap: ((Date) -> Void)?
    
    @State private var vm = CalendarPageViewModel()
    public init(selectedDate: Date, onDayTap: ((Date) -> Void)? = nil) {
        self.selectedDate = selectedDate
        self.onDayTap = onDayTap
    }
    
    public var body: some View {
        GeometryReader { geo in
            let pageWidth = geo.size.width
            
            VStack(alignment: .leading, spacing: .zero) {
                HStack {
                    Text(vm.firstDayMonth, format: .dateTime.month())
                        .bold()
                    
                    if let lastDayMonth = vm.lastDayMonth {
                        Text("-")
                        
                        Text(lastDayMonth, format: .dateTime.month())
                            .bold()
                    }
                }
                .font(.title2)
                .padding(.horizontal)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: .zero) {
                        ForEach(vm.weeks) { week in
                            WeekRowView(week: week, selectedDate: selectedDate, onDayTap: onDayTap)
                                .frame(width: pageWidth)
                                .id(week.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $vm.currentWeekID)
                .onChange(of: vm.currentWeekID) { _, newID in
                    guard let newID else { return }
                    vm.didLand(on: newID)
                }
            }
        }
    }
}

// MARK: - Week Row

private struct WeekRowView: View {
    let week: Week
    let selectedDate: Date
    var onDayTap: ((Date) -> Void)?
    
    private let calendar = Calendar.current
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(week.days, id: \.self) { date in
                DayCircleView(
                    date: date,
                    isToday: calendar.isDateInToday(date),
                    isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                    onDayTap: { onDayTap?(date) }
                )
            }
        }
    }
}

// MARK: - Day Circle

private struct DayCircleView: View {
    let date: Date
    let isToday: Bool
    let isSelected: Bool
    let onDayTap: () -> Void
    
    private var dayNumber: String {
        "\(Calendar.current.component(.day, from: date))"
    }
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.app : Color.clear)
                    .frame(width: 25, height: 25)
                    .animation(.snappy, value: isSelected)
                
//                ZStack {
//                    Text(dayNumber)
//                        .font(.headline)
//                        .fontWeight(isSelected ? .semibold : .regular)
//                        .foregroundStyle(isSelected ? .white : .primary)
//                }
//                .frame(width: 40, height: 40)
//                .glassEffect(in: .circle)
                
                Button {
                    onDayTap()
                } label: {
                    VStack {
                        Text(dayNumber)
                            .font(.headline)
                            .fontWeight(isSelected ? .semibold : .regular)
                            .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .frame(width: 25, height: 25)
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)
            }
            
            Image(systemName: "circle.fill")
                .resizable()
                .frame(width: 8, height: 8)
                .foregroundStyle(isToday ? .app : .clear)
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 24) {
        CalendarPageView(selectedDate: .now) { date in
            print("Tapped: \(date)")
        }
        
        Divider()
        
        Text("Swipe left/right to navigate weeks")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
    .padding()
}
