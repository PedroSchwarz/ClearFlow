//
//  WatchRoute.swift
//  ClearFlowWatch Watch App
//
//  Created by Pedro Schwarz Rodrigues on 17/05/26.
//

import Foundation

enum WatchRoute: Hashable {
    case taskDetails(TaskItem)
    case focusTimer(TaskItem)
    case project(Project)
}
