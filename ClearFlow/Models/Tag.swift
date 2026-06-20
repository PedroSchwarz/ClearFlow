//
//  Tag.swift
//  ClearFlow
//
//  Created by Pedro Schwarz Rodrigues on 20/06/26.
//

import Foundation
import SwiftData

@Model
final class Tag: Identifiable {
    var id: UUID = UUID()
    var tasks: [TaskItem]? = []
    var label: String = ""
    var createdAt: Date = Date()
    
    init(label: String) {
        self.label = label
        self.createdAt = .now
    }
}
