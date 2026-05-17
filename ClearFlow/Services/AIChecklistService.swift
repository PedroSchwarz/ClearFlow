//
//  AIChecklistService.swift
//  ClearFlow
//

import Foundation
import FoundationModels

@MainActor
final class AIChecklistService {
    static let shared = AIChecklistService()
    
    private init() {}
    
    var isAvailable: Bool {
        SystemLanguageModel.default.availability == .available
    }
    
    func generateChecklist(title: String, notes: String) async throws -> [GeneratedChecklistItem] {
        let session = LanguageModelSession(
            instructions: """
            Generate a checklist of actionable steps to complete the given task. \
            Each step should be a short, clear action item (3-8 words). \
            Order them logically from start to finish.
            """
        )
        
        let prompt = if notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            title
        } else {
            "\(title)\n\nNotes: \(notes)"
        }
        
        let response = try await session.respond(
            to: prompt,
            generating: GeneratedChecklist.self
        )
        
        return response.content.items
    }
}
