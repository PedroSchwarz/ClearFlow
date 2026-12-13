//
//  WatchFocusTimerScreen.swift
//  ClearFlowWatch Watch App
//

import SwiftUI

struct WatchFocusTimerScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @State private var viewModel: FocusTimerViewModel
    
    init(task: TaskItem) {
        _viewModel = State(wrappedValue: FocusTimerViewModel(task: task))
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                timerRing
                    .padding(.vertical)
                
                sessionDots
                
                controlButtons
            }
        }
        .scrollIndicators(.hidden)
        .navigationTitle(viewModel.task.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.isRunning {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip", systemImage: "forward.fill") {
                        viewModel.skip()
                    }
                    .labelStyle(.iconOnly)
                }
            }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: viewModel.hapticTrigger)
        .onReceive(NotificationCenter.default.publisher(for: WKExtension.applicationWillEnterForegroundNotification)) { _ in
            viewModel.handleMovedToForeground()
        }
        .onDisappear {
            viewModel.stop()
        }
    }
    
    // MARK: Timer Ring
    
    private var timerRing: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: 6)
            
            Circle()
                .trim(from: 0, to: viewModel.progress)
                .stroke(
                    phaseColor.gradient,
                    style: StrokeStyle(lineWidth: 6, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .smooth, value: viewModel.progress)
            
            VStack(spacing: 2) {
                Text(viewModel.formattedTime)
                    .font(.system(size: 32, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .smooth, value: viewModel.formattedTime)
                
                Text(viewModel.phaseLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(phaseColor)
                    .animation(reduceMotion ? nil : .smooth, value: viewModel.phase)
            }
        }
        .frame(width: 130, height: 130)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.phaseLabel)
        .accessibilityValue(
            Duration.seconds(max(Int(viewModel.remainingSeconds), 0))
                .formatted(.units(allowed: [.minutes, .seconds], width: .wide))
        )
        .accessibilityAddTraits(.updatesFrequently)
    }
    
    // MARK: Session Dots
    
    private var sessionDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<viewModel.sessionsBeforeLongBreak, id: \.self) { index in
                Circle()
                    .fill(index < viewModel.completedSessions ? phaseColor : Color.gray.opacity(0.4))
                    .frame(width: 6, height: 6)
                    .animation(reduceMotion ? nil : .bouncy, value: viewModel.completedSessions)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Completed sessions")
        .accessibilityValue("\(viewModel.completedSessions) of \(viewModel.sessionsBeforeLongBreak)")
    }
    
    // MARK: Controls
    
    private var controlButtons: some View {
        Group {
            if viewModel.canStart {
                Button {
                    viewModel.start()
                } label: {
                    Label("Start", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .tint(.green)
            } else {
                HStack(spacing: 8) {
                    Button {
                        if viewModel.isPaused {
                            viewModel.resume()
                        } else {
                            viewModel.pause()
                        }
                    } label: {
                        Image(systemName: viewModel.isPaused ? "play.fill" : "pause.fill")
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .tint(.blue)
                    .accessibilityLabel(viewModel.isPaused ? Text("Resume") : Text("Pause"))
                    
                    Button {
                        viewModel.stop()
                    } label: {
                        Image(systemName: "stop.fill")
                    }
                    .tint(.red)
                    .accessibilityLabel("Stop")
                }
            }
        }
    }
    
    // MARK: Helpers
    
    private var phaseColor: Color {
        switch viewModel.phase {
        case .idle: .skills
        case .focusing: .financial
        case .shortBreak: .skills
        case .longBreak: .app
        }
    }
}
