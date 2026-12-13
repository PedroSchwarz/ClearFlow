//
//  FocusTimerScreen.swift
//  ClearFlow
//

import SwiftUI

struct FocusTimerScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    
    @State private var viewModel: FocusTimerViewModel
    
    init(task: TaskItem) {
        _viewModel = State(wrappedValue: FocusTimerViewModel(task: task))
    }
    
    var body: some View {
        NavigationStack {
            ScreenBackground {
                VStack(spacing: 32) {
                    Spacer()
                    
                    taskHeader
                    
                    timerRing
                    
                    sessionDots
                    
                    Spacer()
                    
                    controlButtons
                }
                .padding()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        viewModel.stop()
                        dismiss()
                    }
                    .labelStyle(.iconOnly)
                    .buttonBorderShape(.circle)
                }
                
                if viewModel.isRunning {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Skip", systemImage: "forward.fill") {
                            viewModel.skip()
                        }
                        .labelStyle(.iconOnly)
                    }
                }
            }
            .sensoryFeedback(.impact(weight: .heavy), trigger: viewModel.hapticTrigger)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                viewModel.handleMovedToForeground()
            }
        }
    }
    
    // MARK: Task Header
    
    @ViewBuilder
    private var taskHeader: some View {
        let imageFont: Font = horizontalSizeClass == .regular ? .title2 : .caption
        let font: Font = horizontalSizeClass == .regular ? .largeTitle : .title2
        
        HStack(spacing: 8) {
            Image(systemName: "circle.fill")
                .foregroundStyle(viewModel.task.color)
                .font(imageFont)
                .shadow(radius: 2)
                .accessibilityHidden(true)
            
            Text(viewModel.task.title)
                .font(font)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal)
    }
    
    // MARK: Timer Ring
    
    @ViewBuilder
    private var timerRing: some View {
        let size: CGFloat = horizontalSizeClass == .regular ? 500 : 320
        let lineWidth: CGFloat = horizontalSizeClass == .regular ? 20 : 12
        let fontSize: CGFloat = horizontalSizeClass == .regular ? 64 : 56
        
        ZStack {
            Circle()
                .stroke(Color(.systemGray5), lineWidth: lineWidth)
            
            Circle()
                .trim(from: 0, to: viewModel.progress)
                .stroke(
                    phaseColor.gradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .smooth, value: viewModel.progress)
            
            Text(viewModel.formattedTime)
                .font(.system(size: fontSize, weight: .thin, design: .rounded))
                .monospacedDigit()
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(reduceMotion ? nil : .smooth, value: viewModel.formattedTime)
            
            phaseLabel
                .offset(y: 50)
        }
        .frame(width: size, height: size)
        // The label sits at a fixed offset under the digits, so it stops growing before it overlaps them.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.phaseLabel)
        .accessibilityValue(remainingTimeDescription)
        .accessibilityAddTraits(.updatesFrequently)
    }
    
    private var remainingTimeDescription: String {
        Duration.seconds(max(Int(viewModel.remainingSeconds), 0))
            .formatted(.units(allowed: [.minutes, .seconds], width: .wide))
    }
    
    // MARK: Phase Label
    
    private var phaseLabel: some View {
        Text(viewModel.phaseLabel)
            .font(.title2.weight(.semibold))
            .foregroundStyle(phaseColor)
            .animation(reduceMotion ? nil : .smooth, value: viewModel.phase)
    }
    
    // MARK: Session Dots
    
    private var sessionDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<viewModel.sessionsBeforeLongBreak, id: \.self) { index in
                Circle()
                    .fill(index < viewModel.completedSessions ? phaseColor : Color(.systemGray4))
                    .frame(width: 10, height: 10)
                    .overlay {
                        if differentiateWithoutColor, index >= viewModel.completedSessions {
                            Circle()
                                .fill(Color(.systemBackground))
                                .padding(2)
                        }
                    }
                    .animation(reduceMotion ? nil : .bouncy, value: viewModel.completedSessions)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Completed sessions")
        .accessibilityValue("\(viewModel.completedSessions) of \(viewModel.sessionsBeforeLongBreak)")
    }
    
    // MARK: Controls
    
    @ViewBuilder
    private var controlButtons: some View {
        let bottomPadding: CGFloat = horizontalSizeClass == .regular ? 16 : 0
        let controlSize: ControlSize = horizontalSizeClass == .regular ? .large : .regular
        
        VStack(spacing: 12) {
            if viewModel.canStart {
                Button {
                    viewModel.start()
                } label: {
                    Label("Start Focus", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                }
                .buttonStyle(.glass)
                .controlSize(controlSize)
                .tint(.green)
            } else {
                HStack(spacing: 16) {
                    Button {
                        if viewModel.isPaused {
                            viewModel.resume()
                        } else {
                            viewModel.pause()
                        }
                    } label: {
                        Label(
                            viewModel.isPaused ? "Resume" : "Pause",
                            systemImage: viewModel.isPaused ? "play.fill" : "pause.fill"
                        )
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                        .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(controlSize)
                    
                    Button {
                        viewModel.stop()
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                            .frame(maxWidth: .infinity)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.glass)
                    .controlSize(controlSize)
                    .tint(.red)
                }
            }
        }
        .padding(.bottom, bottomPadding)
        .frame(maxWidth: 600, alignment: .center)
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

#Preview {
    FocusTimerScreen(
        task: .init(title: "Design the new feature", notes: "", dueDate: .now, notify: false)
    )
}
