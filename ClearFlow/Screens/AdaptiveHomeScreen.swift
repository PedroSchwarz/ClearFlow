//
//  AdaptiveHomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI

struct AdaptiveHomeScreen: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    @State private var selectedTab: AppTab = .tasks
    /// Nil until the first layout, so iPad starts in the split view.
    @State private var windowWidth: CGFloat?

    /// The narrowest window that fits the sidebar (up to 420 points) beside a
    /// usable detail column. Narrower regular-width windows, like the unfolded
    /// iPhone Duo or a small Stage Manager window, would get the sidebar laid
    /// over a dimmed detail column, so they use the single-column screens.
    private static let splitMinimumWidth: CGFloat = 800

    private var usesSplitView: Bool {
        horizontalSizeClass == .regular && (windowWidth ?? .infinity) >= Self.splitMinimumWidth
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Daily Tasks", systemImage: "checklist", value: AppTab.tasks) {
                if usesSplitView {
                    SplitHomeScreen()
                } else {
                    HomeScreen()
                }
            }

            Tab("Projects", systemImage: "rectangle.3.group.fill", value: AppTab.projects) {
                if usesSplitView {
                    SplitProjectsScreen()
                } else {
                    ProjectsScreen()
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            windowWidth = width
        }
        .background { ReviewPromptTrigger() }
        #if DEBUG
        .onAppear {
            if DemoData.opensProjectsTab { selectedTab = .projects }
        }
        #endif
    }
}

private enum AppTab: Hashable {
    case tasks, projects
}

#Preview {
    AdaptiveHomeScreen()
}
