//
//  ClearFlowWidgetBundle.swift
//  ClearFlowWidget
//
//  Created by Pedro Schwarz Rodrigues.
//

import SwiftUI
import WidgetKit

@main
struct ClearFlowWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayTasksWidget()
        TaskProgressWidget()
        TaskActivityConfiguration()
    }
}
