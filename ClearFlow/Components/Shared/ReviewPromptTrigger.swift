//
//  ReviewPromptTrigger.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 16/11/26.
//

import SwiftUI
import StoreKit
import SwiftData

/// Invisible view that asks for an App Store review at most once per app version:
/// after the user has opened the app a few times, or right after they complete a task.
struct ReviewPromptTrigger: View {
    @Environment(\.requestReview) private var requestReview

    @Query(filter: #Predicate<TaskItem> { $0.completed }) private var completedTasks: [TaskItem]

    @AppStorage("appCycle") private var appCycle: Int = 0
    @AppStorage("lastReviewRequestVersion") private var lastReviewRequestVersion: String = ""

    private var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onAppear {
                appCycle += 1
                if appCycle >= 10 { requestReviewIfAppropriate() }
            }
            .onChange(of: completedTasks.count) { oldValue, newValue in
                if newValue > oldValue { requestReviewIfAppropriate() }
            }
    }

    // MARK: Request Review

    private func requestReviewIfAppropriate() {
        #if DEBUG
        if DemoData.isEnabled { return }
        #endif

        guard appCycle >= 2, lastReviewRequestVersion != currentVersion else { return }
        lastReviewRequestVersion = currentVersion

        Task {
            // Let row animations or a dismissing sheet finish first.
            try? await Task.sleep(for: .seconds(1.5))
            requestReview()
        }
    }
}
