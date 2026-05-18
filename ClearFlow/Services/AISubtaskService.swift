//
//  AISubtaskService.swift
//  ClearFlow
//

import Foundation
import FoundationModels

@MainActor
final class AISubtaskService {
    static let shared = AISubtaskService()
    
    private init() {}
    
    var isAvailable: Bool {
        SystemLanguageModel.default.availability == .available
    }
    
    func breakIntoSubtasks(title: String, notes: String) async throws -> [GeneratedSubtask] {
        let session = LanguageModelSession(
            instructions: """
            Break the given task into smaller, independent subtasks. \
            Each subtask should have a short title (3-7 words) and a brief note \
            explaining what it involves. Order them logically.
            """
        )
        
        let prompt = if notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            title
        } else {
            "\(title)\n\nNotes: \(notes)"
        }
        
        let response = try await session.respond(
            to: prompt,
            generating: GeneratedSubtaskList.self
        )
        
        return response.content.subtasks
    }
}
