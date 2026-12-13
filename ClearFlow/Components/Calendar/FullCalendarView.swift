//
//  FullCalendarView.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 20/06/26.
//

import SwiftUI

struct FullCalendarView: View {
    @State private var displayedMonth: Date

    let selectedDate: Date
    let tasksPerDay: [Date: [TaskItem]]
    let onDayTap: (Date) -> Void

    private let calendar = Calendar.current
    private let columns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let weekdaySymbols: [String] = {
        var symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        let sunday = symbols.removeFirst()
        symbols.append(sunday)
        return symbols
    }()

    private static let weekdayNames: [String] = {
        var symbols = Calendar.current.standaloneWeekdaySymbols
        let sunday = symbols.removeFirst()
        symbols.append(sunday)
        return symbols
    }()

    init(selectedDate: Date, tasksPerDay: [Date: [TaskItem]], onDayTap: @escaping (Date) -> Void) {
        self.selectedDate = selectedDate
        self.tasksPerDay = tasksPerDay
        self.onDayTap = onDayTap
        _displayedMonth = .init(initialValue: selectedDate)
    }

    private var monthGrid: [Date] {
        guard let firstOfMonth = calendar.dateInterval(of: .month, for: displayedMonth)?.start else { return [] }
        let weekday = calendar.component(.weekday, from: firstOfMonth)
        let daysFromMonday = (weekday - 2 + 7) % 7
        guard let gridStart = calendar.date(byAdding: .day, value: -daysFromMonday, to: firstOfMonth) else { return [] }
        return (0..<42).compactMap { calendar.date(byAdding: .day, value: $0, to: gridStart) }
    }

    private func isInDisplayedMonth(_ date: Date) -> Bool {
        calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month)
    }

    private func countColor(for date: Date) -> Color {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: .now)
        guard day < today else { return .primary }
        let tasks = tasksPerDay[date, default: []]
        guard tasks.isEmpty == false else { return .secondary.opacity(0.4) }
        let progress = Double(tasks.filter(\.completed).count) / Double(tasks.count)
        switch progress {
        case 1.0: return .green
        case 0.66..<1.0: return .blue
        case 0.33..<0.66: return .orange
        default: return .red
        }
    }

    private func completedCount(for date: Date) -> Int? {
        guard calendar.startOfDay(for: date) < calendar.startOfDay(for: .now) else { return nil }
        return tasksPerDay[date, default: []].filter(\.completed).count
    }

    private func goToPreviousMonth() {
        if let date = calendar.date(byAdding: .month, value: -1, to: displayedMonth) {
            withAnimation(reduceMotion ? nil : .snappy) { displayedMonth = date }
        }
    }

    private func goToNextMonth() {
        if let date = calendar.date(byAdding: .month, value: 1, to: displayedMonth) {
            withAnimation(reduceMotion ? nil : .snappy) { displayedMonth = date }
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button {
                    goToPreviousMonth()
                } label: {
                    Label("Previous Month", systemImage: "chevron.left")
                        .labelStyle(.iconOnly)
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)

                Spacer()

                Text(displayedMonth, format: .dateTime.month(.wide).year())
                    .font(.title2.bold())
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                Button {
                    goToNextMonth()
                } label: {
                    Label("Next Month", systemImage: "chevron.right")
                        .labelStyle(.iconOnly)
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)
            }
            .padding(.horizontal)

            HStack(spacing: 4) {
                ForEach(Array(Self.weekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                    Text(symbol)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(Self.weekdayNames.indices.contains(index) ? Self.weekdayNames[index] : symbol)
                }
            }
            .padding(.horizontal)

            LazyVGrid(columns: columns, spacing: 24) {
                ForEach(monthGrid, id: \.self) { date in
                    DayCircleView(
                        date: date,
                        tasksCount: tasksPerDay[date, default: []].count,
                        completedTasksCount: completedCount(for: date),
                        countColor: countColor(for: date),
                        isToday: calendar.isDateInToday(date),
                        isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                        onDayTap: { onDayTap(date) }
                    )
                    .opacity(isInDisplayedMonth(date) ? 1 : 0.3)
                }
            }
            .padding(.horizontal)
            .transaction { transaction in
                transaction.animation = nil
            }

            Spacer()
        }
        .padding(.top)
    }
}

#Preview {
    FullCalendarView(selectedDate: .now, tasksPerDay: [:]) { date in
        print("Tapped: \(date)")
    }
}
