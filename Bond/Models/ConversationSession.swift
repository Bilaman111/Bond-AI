//
//  ConversationSession.swift
//  Bond
//
//  Model for saved chat assist sessions
//

import Foundation
import SwiftData

@Model
final class ConversationSession {
    // MARK: - Properties
    // CloudKit requires default values for all non-optional properties
    var id: UUID = UUID()
    var personId: UUID = UUID()  // Link to Person
    var pastedConversation: String = ""
    var intentRaw: String = ChatIntent.calm.rawValue  // calm, flirty, direct
    var generatedRepliesJSON: String = "[]"  // JSON array of reply strings
    var createdAt: Date = Date()
    var isSaved: Bool = false

    // MARK: - Computed Properties
    var intent: ChatIntent {
        get { ChatIntent(rawValue: intentRaw) ?? .calm }
        set { intentRaw = newValue.rawValue }
    }

    var replies: [String] {
        get {
            guard let data = generatedRepliesJSON.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([String].self, from: data) else {
                return []
            }
            return decoded
        }
        set {
            if let encoded = try? JSONEncoder().encode(newValue),
               let jsonString = String(data: encoded, encoding: .utf8) {
                generatedRepliesJSON = jsonString
            }
        }
    }

    var conversationPreview: String {
        let trimmed = pastedConversation.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count <= 40 {
            return trimmed
        }
        return String(trimmed.prefix(40)) + "..."
    }

    // MARK: - Initialization
    init(
        personId: UUID,
        pastedConversation: String,
        intent: ChatIntent,
        replies: [String],
        isSaved: Bool = false
    ) {
        self.id = UUID()
        self.personId = personId
        self.pastedConversation = pastedConversation
        self.intentRaw = intent.rawValue
        self.createdAt = Date()
        self.isSaved = isSaved

        // Encode replies to JSON
        if let encoded = try? JSONEncoder().encode(replies),
           let jsonString = String(data: encoded, encoding: .utf8) {
            self.generatedRepliesJSON = jsonString
        } else {
            self.generatedRepliesJSON = "[]"
        }
    }
}
