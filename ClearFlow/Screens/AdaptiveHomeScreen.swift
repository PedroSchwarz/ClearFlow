//
//  AdaptiveHomeScreen.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI

struct AdaptiveHomeScreen: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    var body: some View {
        TabView {
            Tab("Daily Tasks", systemImage: "checklist") {
                if horizontalSizeClass == .regular {
                    SplitHomeScreen()
                } else {
                    HomeScreen()
                }
            }
            
            Tab("Projects", systemImage: "rectangle.3.group.fill") {
                if horizontalSizeClass == .regular {
                    SplitProjectsScreen()
                } else {
                    ProjectsScreen()
                }
            }
        }
    }
}

#Preview {
    AdaptiveHomeScreen()
}
