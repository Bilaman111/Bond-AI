//
//  ChatMessage.swift
//  Bond
//
//  Model for conversational AI chat messages
//

import Foundation

enum MessageRole: String, Codable {
    case user
    case assistant
}

struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: MessageRole
    let content: String
    let suggestions: [String]?
    let timestamp: Date

    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        suggestions: [String]? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.suggestions = suggestions
        self.timestamp = timestamp
    }

    // MARK: - Factory Methods

    static func user(_ content: String) -> ChatMessage {
        ChatMessage(role: .user, content: content)
    }

    static func assistant(_ content: String, suggestions: [String]? = nil) -> ChatMessage {
        ChatMessage(role: .assistant, content: content, suggestions: suggestions)
    }

    // MARK: - Initial Prompts

    static func initialPrompt(for category: SuggestionCategory, personName: String) -> ChatMessage {
        let content: String
        switch category {
        case .date:
            content = "Hey! So you want to plan something with \(personName) - nice! What kind of vibe are you thinking? Something chill, romantic, adventurous? Tell me what sounds fun."
        case .gift:
            content = "Ooh gift time for \(personName)! Love it. What's the occasion? And any idea on budget or if they're more into experiences or actual stuff?"
        case .text:
            content = "Alright, let's figure out what to say to \(personName). What's going on - are you starting a convo, replying to something, or just want to reach out?"
        default:
            content = "Hey! What's up with \(personName)? How can I help?"
        }
        return ChatMessage(role: .assistant, content: content)
    }
}
