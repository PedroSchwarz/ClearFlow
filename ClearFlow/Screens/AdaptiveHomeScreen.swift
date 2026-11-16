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
    
    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Daily Tasks", systemImage: "checklist", value: AppTab.tasks) {
                if horizontalSizeClass == .regular {
                    SplitHomeScreen()
                } else {
                    HomeScreen()
                }
            }
            
            Tab("Projects", systemImage: "rectangle.3.group.fill", value: AppTab.projects) {
                if horizontalSizeClass == .regular {
                    SplitProjectsScreen()
                } else {
                    ProjectsScreen()
                }
            }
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
