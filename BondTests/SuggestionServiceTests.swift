//
//  SuggestionServiceTests.swift
//  BondTests
//
//  Unit tests for SuggestionService
//

import Testing
import Foundation
@testable import Bond

struct SuggestionServiceTests {

    // MARK: - Mock Suggestion Tests

    @Test func mockSuggestionsForTextCategory() async {
        let service = await SuggestionService.shared
        let suggestions = await service.generateMockSuggestions(category: .text)

        #expect(suggestions.count == 3)
        #expect(suggestions.allSatisfy { !$0.content.isEmpty })
        #expect(suggestions.allSatisfy { !$0.rationale.isEmpty })
    }

    @Test func mockSuggestionsForDateCategory() async {
        let service = await SuggestionService.shared
        let suggestions = await service.generateMockSuggestions(category: .date)

        #expect(suggestions.count == 3)
        #expect(suggestions.allSatisfy { $0.title != nil })
    }

    @Test func mockSuggestionsForGiftCategory() async {
        let service = await SuggestionService.shared
        let suggestions = await service.generateMockSuggestions(category: .gift)

        #expect(suggestions.count == 3)
    }

    @Test func mockSuggestionsForConnectionCategory() async {
        let service = await SuggestionService.shared
        let suggestions = await service.generateMockSuggestions(category: .connection)

        #expect(suggestions.count == 3)
    }

    // MARK: - Mock Chat Reply Tests

    @Test func mockChatRepliesForCalmIntent() async {
        let service = await SuggestionService.shared
        let replies = await service.generateMockChatReplies(intent: .calm)

        #expect(replies.count == 3)
        #expect(replies.allSatisfy { !$0.isEmpty })
    }

    @Test func mockChatRepliesForFlirtyIntent() async {
        let service = await SuggestionService.shared
        let replies = await service.generateMockChatReplies(intent: .flirty)

        #expect(replies.count == 3)
    }

    @Test func mockChatRepliesForDirectIntent() async {
        let service = await SuggestionService.shared
        let replies = await service.generateMockChatReplies(intent: .direct)

        #expect(replies.count == 3)
    }
}

// MARK: - Suggestion Service Error Tests

struct SuggestionServiceErrorTests {

    @Test func offlineErrorDescription() {
        let error = SuggestionServiceError.offline
        #expect(error.localizedDescription == "You're offline. Connect to get suggestions.")
    }

    @Test func rateLimitErrorDescription() {
        let error = SuggestionServiceError.rateLimit
        #expect(error.localizedDescription == "Too many requests. Try again in a moment.")
    }

    @Test func serverErrorDescription() {
        let error = SuggestionServiceError.serverError
        #expect(error.localizedDescription == "Something went wrong. Please try again.")
    }
}

// MARK: - Suggestion Model Tests

struct SuggestionModelTests {

    @Test func suggestionInitialization() {
        let suggestion = Suggestion(
            title: "Test Title",
            content: "Test content",
            rationale: "Test rationale"
        )

        #expect(suggestion.title == "Test Title")
        #expect(suggestion.content == "Test content")
        #expect(suggestion.rationale == "Test rationale")
        #expect(suggestion.sourceURL == nil)
    }

    @Test func suggestionWithSourceURL() {
        let suggestion = Suggestion(
            title: "Date Idea",
            content: "Visit the museum",
            rationale: "Great for learning",
            sourceURL: "https://example.com/museum"
        )

        #expect(suggestion.sourceURL == "https://example.com/museum")
    }
}

// MARK: - Person Context Tests

struct PersonContextTests {

    @Test func personContextEncoding() throws {
        let context = PersonContext(
            name: "John",
            relationshipType: "friend",
            zodiac: "Leo",
            memories: ["Memory 1", "Memory 2"],
            upcomingDates: [UpcomingDateDTO(type: "birthday", date: "2025-05-15")]
        )

        let data = try JSONEncoder().encode(context)
        let decoded = try JSONDecoder().decode(PersonContext.self, from: data)

        #expect(decoded.name == "John")
        #expect(decoded.relationshipType == "friend")
        #expect(decoded.zodiac == "Leo")
        #expect(decoded.memories.count == 2)
        #expect(decoded.upcomingDates.count == 1)
    }

    @Test func personContextWithNilZodiac() throws {
        let context = PersonContext(
            name: "Jane",
            relationshipType: "partner",
            zodiac: nil,
            memories: [],
            upcomingDates: []
        )

        let data = try JSONEncoder().encode(context)
        let decoded = try JSONDecoder().decode(PersonContext.self, from: data)

        #expect(decoded.zodiac == nil)
    }
}

// MARK: - Suggestion Request Tests

struct SuggestionRequestTests {

    @Test func suggestionRequestEncoding() throws {
        let context = PersonContext(
            name: "Test",
            relationshipType: "friend",
            zodiac: nil,
            memories: [],
            upcomingDates: []
        )

        let request = SuggestionRequest(
            personContext: context,
            category: "text",
            location: "New York",
            mode: nil
        )

        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(SuggestionRequest.self, from: data)

        #expect(decoded.category == "text")
        #expect(decoded.location == "New York")
        #expect(decoded.mode == nil)
    }
}

// MARK: - Chat Reply Request Tests

struct ChatReplyRequestTests {

    @Test func chatReplyRequestEncoding() throws {
        let context = PersonContext(
            name: "Test",
            relationshipType: "partner",
            zodiac: nil,
            memories: [],
            upcomingDates: []
        )

        let request = ChatReplyRequest(
            personContext: context,
            mode: "chat-reply",
            intent: "calm",
            conversation: "Hey, how are you?"
        )

        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(ChatReplyRequest.self, from: data)

        #expect(decoded.mode == "chat-reply")
        #expect(decoded.intent == "calm")
        #expect(decoded.conversation == "Hey, how are you?")
    }
}
