//
//  Route.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 10/05/26.
//

import SwiftUI

enum Route: Hashable {
    case saveTask(task: TaskItem?)
    case task(task: TaskItem)
    case settings
}
