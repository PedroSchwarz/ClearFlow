//
//  FocusTimerViewModel.swift
//  ClearFlow
//

import SwiftUI

enum FocusTimerPhase: Equatable {
    case idle
    case focusing
    case shortBreak
    case longBreak
}

@MainActor
@Observable
final class FocusTimerViewModel {
    // MARK: Configuration
    
    let focusDuration: TimeInterval = 25 * 60
    let shortBreakDuration: TimeInterval = 5 * 60
    let longBreakDuration: TimeInterval = 15 * 60
    let sessionsBeforeLongBreak: Int = 4
    
    // MARK: State
    
    let task: TaskItem
    
    private(set) var phase: FocusTimerPhase = .idle
    private(set) var completedSessions: Int = 0
    private(set) var isPaused: Bool = false
    private(set) var remainingSeconds: TimeInterval = 25 * 60
    private(set) var progress: Double = 0
    
    var hapticTrigger: Bool = false
    
    // MARK: Private
    
    private var targetEndDate: Date? = nil
    private var remainingAtPause: TimeInterval = 0
    private var displayLink: Timer? = nil
    
    private let notificationService: NotificationService
    
    // MARK: Init
    
    init(task: TaskItem, notificationService: NotificationService? = nil) {
        self.task = task
        self.notificationService = notificationService ?? NotificationService.shared
    }
    
    // MARK: Computed Properties
    
    var phaseLabel: String {
        switch phase {
        case .idle: "Ready"
        case .focusing: "Focus"
        case .shortBreak: "Short Break"
        case .longBreak: "Long Break"
        }
    }
    
    var currentPhaseDuration: TimeInterval {
        switch phase {
        case .idle, .focusing: focusDuration
        case .shortBreak: shortBreakDuration
        case .longBreak: longBreakDuration
        }
    }
    
    var formattedTime: String {
        let total = max(Int(remainingSeconds), 0)
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    var isRunning: Bool {
        phase != .idle && !isPaused
    }
    
    var canStart: Bool {
        phase == .idle
    }
    
    // MARK: Actions
    
    func start() {
        phase = .focusing
        completedSessions = 0
        beginCountdown(duration: focusDuration)
    }
    
    func pause() {
        guard isRunning, let endDate = targetEndDate else { return }
        isPaused = true
        remainingAtPause = max(0, endDate.timeIntervalSinceNow)
        targetEndDate = nil
        stopDisplayLink()
        cancelPhaseNotification()
    }
    
    func resume() {
        guard isPaused else { return }
        isPaused = false
        beginCountdown(duration: remainingAtPause)
    }
    
    func stop() {
        phase = .idle
        isPaused = false
        targetEndDate = nil
        remainingAtPause = 0
        remainingSeconds = focusDuration
        progress = 0
        stopDisplayLink()
        cancelPhaseNotification()
    }
    
    func skip() {
        stopDisplayLink()
        cancelPhaseNotification()
        transitionToNextPhase()
    }
    
    func handleMovedToForeground() {
        guard isRunning, let endDate = targetEndDate else { return }
        let remaining = endDate.timeIntervalSinceNow
        if remaining <= 0 {
            transitionToNextPhase()
        } else {
            updateDisplay()
            startDisplayLink()
        }
    }
    
    // MARK: Private - Countdown
    
    private func beginCountdown(duration: TimeInterval) {
        let dur = max(duration, 0)
        targetEndDate = Date().addingTimeInterval(dur)
        remainingSeconds = dur
        let total = currentPhaseDuration
        progress = total > 0 ? 1.0 - (dur / total) : 0
        
        startDisplayLink()
        schedulePhaseNotification(in: dur)
    }
    
    private func startDisplayLink() {
        stopDisplayLink()
        displayLink = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateDisplay()
            }
        }
    }
    
    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }
    
    private func updateDisplay() {
        guard let endDate = targetEndDate else { return }
        let remaining = endDate.timeIntervalSinceNow
        
        if remaining <= 0 {
            remainingSeconds = 0
            progress = 1.0
            stopDisplayLink()
            transitionToNextPhase()
        } else {
            remainingSeconds = remaining
            let total = currentPhaseDuration
            progress = total > 0 ? 1.0 - (remaining / total) : 0
        }
    }
    
    // MARK: Private - Phase Transitions
    
    private func transitionToNextPhase() {
        hapticTrigger.toggle()
        
        switch phase {
        case .focusing:
            completedSessions += 1
            if completedSessions >= sessionsBeforeLongBreak {
                phase = .longBreak
                beginCountdown(duration: longBreakDuration)
            } else {
                phase = .shortBreak
                beginCountdown(duration: shortBreakDuration)
            }
        case .shortBreak:
            phase = .focusing
            beginCountdown(duration: focusDuration)
        case .longBreak:
            completedSessions = 0
            phase = .idle
            remainingSeconds = focusDuration
            progress = 0
        case .idle:
            break
        }
    }
    
    // MARK: Private - Notifications
    
    private func schedulePhaseNotification(in timeInterval: TimeInterval) {
        let title: String
        let body: String
        
        switch phase {
        case .focusing:
            title = "Focus session complete!"
            body = "Time for a break. You were working on: \(task.title)"
        case .shortBreak:
            title = "Break is over"
            body = "Ready to focus on \(task.title) again?"
        case .longBreak:
            title = "Long break is over"
            body = "Great work on \(task.title)! Ready for another round?"
        case .idle:
            return
        }
        
        Task {
            await notificationService.scheduleFocusTimerNotification(
                taskTitle: task.title,
                title: title,
                body: body,
                in: timeInterval
            )
        }
    }
    
    private func cancelPhaseNotification() {
        notificationService.cancelFocusTimerNotification()
    }
    

}
