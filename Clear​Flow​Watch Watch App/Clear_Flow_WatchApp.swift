//
//  Clear_Flow_WatchApp.swift
//  Clear​Flow​Watch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import SwiftUI
import SwiftData

@main
struct Clear_Flow_Watch_Watch_AppApp: App {
    private let container = ModelContainerProvider.makeContainer()
    
    var body: some Scene {
        WindowGroup {
            WatchTaskListScreen()
        }
        .modelContainer(container)
    }
}
