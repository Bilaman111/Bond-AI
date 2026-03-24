//
//  SuggestionService.swift
//  Bond
//
//  Handles AI suggestion requests via Supabase Edge Function
//

import Foundation
import SwiftUI

class SuggestionService: ObservableObject {
    static let shared = SuggestionService()

    @Published var isLoading = false
    @Published var error: SuggestionServiceError?

    private let baseURL = "https://aciewewldntxdzpvzahs.supabase.co/functions/v1/suggest"

    private init() {}

    // MARK: - Generate Suggestions

    func generateSuggestions(
        for person: Person,
        category: SuggestionCategory,
        location: String? = nil,
        mode: String? = nil,
        userContext: String? = nil
    ) async throws -> [Suggestion] {
        isLoading = true
        error = nil

        defer { isLoading = false }

        // Build context from person data
        let context = buildContext(for: person)

        // Create request with optional location, mode, and user context
        let request = SuggestionRequest(
            personContext: context,
            category: category.rawValue,
            location: location,
            mode: mode,
            userContext: userContext
        )

        // Make API call
        do {
            let response = try await performRequest(request)
            return response.suggestions.map { dto in
                Suggestion(
                    title: dto.title,
                    content: dto.content,
                    rationale: dto.rationale,
                    sourceURL: dto.sourceURL
                )
            }
        } catch let serviceError as SuggestionServiceError {
            self.error = serviceError
            throw serviceError
        } catch {
            let serviceError = SuggestionServiceError.serverError
            self.error = serviceError
            throw serviceError
        }
    }

    // MARK: - Build Context

    private func buildContext(for person: Person) -> PersonContext {
        // Get recent memories (limit to avoid token overflow)
        let memories = person.memories
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(10)
            .map { $0.text }

        // Get upcoming dates
        let upcomingDates = person.importantDates
            .compactMap { date -> UpcomingDateDTO? in
                guard let next = date.nextOccurrence else { return nil }
                return UpcomingDateDTO(
                    type: date.dateType.rawValue,
                    date: ISO8601DateFormatter().string(from: next)
                )
            }

        return PersonContext(
            name: person.name,
            relationshipType: person.relationshipType.rawValue,
            zodiac: person.zodiacSign != .unknown ? person.zodiacSign.rawValue : nil,
            memories: Array(memories),
            upcomingDates: upcomingDates
        )
    }

    // MARK: - API Request

    private func performRequest(_ request: SuggestionRequest) async throws -> SuggestionResponse {
        guard let url = URL(string: baseURL) else {
            throw SuggestionServiceError.serverError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &urlRequest)
        urlRequest.timeoutInterval = APIConfig.requestTimeout

        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            throw SuggestionServiceError.serverError
        }

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SuggestionServiceError.serverError
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let response = try JSONDecoder().decode(SuggestionResponse.self, from: data)
                return response
            } catch {
                throw SuggestionServiceError.serverError
            }
        case 429:
            throw SuggestionServiceError.rateLimit
        case 500, 502, 503:
            throw SuggestionServiceError.serverError
        default:
            throw SuggestionServiceError.serverError
        }
    }

    // MARK: - Generate Text Suggestions from Screenshot (Vision AI)

    func generateTextSuggestionsFromScreenshot(
        for person: Person,
        screenshotData: Data,
        tone: ChatIntent
    ) async throws -> [Suggestion] {
        isLoading = true
        error = nil

        defer { isLoading = false }

        // Build context from person data
        let context = buildContext(for: person)

        // Convert image to base64
        let screenshotBase64 = screenshotData.base64EncodedString()

        // Create vision text request
        let request = VisionTextRequest(
            personContext: context,
            screenshotBase64: screenshotBase64,
            tone: tone.rawValue
        )

        // Make API call
        do {
            let response = try await performVisionTextRequest(request)
            return response.suggestions.map { dto in
                Suggestion(
                    title: dto.title,
                    content: dto.content,
                    rationale: dto.rationale,
                    sourceURL: dto.sourceURL
                )
            }
        } catch let serviceError as SuggestionServiceError {
            self.error = serviceError
            throw serviceError
        } catch {
            let serviceError = SuggestionServiceError.serverError
            self.error = serviceError
            throw serviceError
        }
    }

    private func performVisionTextRequest(_ request: VisionTextRequest) async throws -> SuggestionResponse {
        guard let url = URL(string: baseURL) else {
            throw SuggestionServiceError.serverError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &urlRequest)
        urlRequest.timeoutInterval = 60 // Longer timeout for vision processing

        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            throw SuggestionServiceError.serverError
        }

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SuggestionServiceError.serverError
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let response = try JSONDecoder().decode(SuggestionResponse.self, from: data)
                return response
            } catch {
                throw SuggestionServiceError.serverError
            }
        case 429:
            throw SuggestionServiceError.rateLimit
        case 500, 502, 503:
            throw SuggestionServiceError.serverError
        default:
            throw SuggestionServiceError.serverError
        }
    }

    // MARK: - Generate Chat Replies

    func generateChatReplies(
        for person: Person,
        intent: ChatIntent,
        conversation: String
    ) async throws -> [String] {
        isLoading = true
        error = nil

        defer { isLoading = false }

        // Build context from person data
        let context = buildContext(for: person)

        // Create chat reply request
        let request = ChatReplyRequest(
            personContext: context,
            mode: "chat-reply",
            intent: intent.rawValue,
            conversation: conversation
        )

        // Make API call
        do {
            let response = try await performChatReplyRequest(request)
            return response.suggestions.map { $0.content }
        } catch let serviceError as SuggestionServiceError {
            self.error = serviceError
            throw serviceError
        } catch {
            let serviceError = SuggestionServiceError.serverError
            self.error = serviceError
            throw serviceError
        }
    }

    private func performChatReplyRequest(_ request: ChatReplyRequest) async throws -> SuggestionResponse {
        guard let url = URL(string: baseURL) else {
            throw SuggestionServiceError.serverError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &urlRequest)
        urlRequest.timeoutInterval = APIConfig.requestTimeout

        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            throw SuggestionServiceError.serverError
        }

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SuggestionServiceError.serverError
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let response = try JSONDecoder().decode(SuggestionResponse.self, from: data)
                return response
            } catch {
                throw SuggestionServiceError.serverError
            }
        case 429:
            throw SuggestionServiceError.rateLimit
        case 500, 502, 503:
            throw SuggestionServiceError.serverError
        default:
            throw SuggestionServiceError.serverError
        }
    }

    // MARK: - Generate Conversational Suggestions

    struct ConversationalResponse {
        let message: String
        let suggestions: [String]?
    }

    func generateConversationalSuggestions(
        for person: Person,
        category: SuggestionCategory,
        conversation: String,
        userMessage: String,
        location: String? = nil
    ) async throws -> ConversationalResponse {
        // Build context from person data
        let context = buildContext(for: person)

        // Create conversational request
        let request = ConversationalRequest(
            personContext: context,
            category: category.rawValue,
            conversation: conversation,
            userMessage: userMessage,
            mode: "conversational",
            location: location
        )

        // Make API call
        do {
            let response = try await performConversationalRequest(request)
            return ConversationalResponse(
                message: response.message,
                suggestions: response.suggestions
            )
        } catch let serviceError as SuggestionServiceError {
            self.error = serviceError
            throw serviceError
        } catch {
            let serviceError = SuggestionServiceError.serverError
            self.error = serviceError
            throw serviceError
        }
    }

    private func performConversationalRequest(_ request: ConversationalRequest) async throws -> ConversationalSuggestionResponse {
        guard let url = URL(string: baseURL) else {
            throw SuggestionServiceError.serverError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &urlRequest)
        urlRequest.timeoutInterval = 45 // Slightly longer for conversation context

        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            throw SuggestionServiceError.serverError
        }

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SuggestionServiceError.serverError
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let response = try JSONDecoder().decode(ConversationalSuggestionResponse.self, from: data)
                return response
            } catch {
                throw SuggestionServiceError.serverError
            }
        case 429:
            throw SuggestionServiceError.rateLimit
        case 500, 502, 503:
            throw SuggestionServiceError.serverError
        default:
            throw SuggestionServiceError.serverError
        }
    }

    // MARK: - Mock Conversational Suggestions (for development)

    func generateMockConversationalResponse(
        category: SuggestionCategory,
        userMessage: String
    ) -> ConversationalResponse {
        let lowercasedMessage = userMessage.lowercased()

        switch category {
        case .date:
            if lowercasedMessage.contains("romantic") || lowercasedMessage.contains("anniversary") {
                return ConversationalResponse(
                    message: "Okay romantic vibes - I got you! Here are some ideas that could work:",
                    suggestions: [
                        "Rooftop dinner somewhere with a nice view - doesn't have to be fancy, just somewhere you can actually talk",
                        "Grab a bottle of wine and find a spot to watch the sunset together",
                        "Cook dinner together at home - way more intimate than going out honestly"
                    ]
                )
            } else if lowercasedMessage.contains("adventure") || lowercasedMessage.contains("outdoor") || lowercasedMessage.contains("fun") {
                return ConversationalResponse(
                    message: "Yes let's get you two out there! Some ideas:",
                    suggestions: [
                        "Early morning hike somewhere with a good view - bring coffee and snacks",
                        "Try paddleboarding or kayaking if there's water nearby",
                        "Go explore a new neighborhood you've never been to, just walk around and find a random spot for food"
                    ]
                )
            } else if lowercasedMessage.contains("chill") || lowercasedMessage.contains("relaxed") || lowercasedMessage.contains("casual") {
                return ConversationalResponse(
                    message: "Chill sounds perfect. Here's what I'm thinking:",
                    suggestions: [
                        "Movie night but actually put effort into it - build a fort, get fancy snacks, the whole thing",
                        "Find a cozy coffee shop and just hang out for a few hours",
                        "Order takeout from somewhere new and have a picnic at a park"
                    ]
                )
            } else {
                return ConversationalResponse(
                    message: "Cool cool. Is this like a special occasion or more of a random Tuesday kind of thing?",
                    suggestions: nil
                )
            }

        case .gift:
            if lowercasedMessage.contains("budget") || lowercasedMessage.contains("cheap") || lowercasedMessage.contains("not much") || lowercasedMessage.contains("$") {
                return ConversationalResponse(
                    message: "No worries, some of the best gifts don't cost much at all:",
                    suggestions: [
                        "Write them a real letter - not a text, an actual letter about what they mean to you",
                        "Make a playlist of songs that remind you of them or that you think they'd love",
                        "Put together a little basket of their favorite snacks and treats"
                    ]
                )
            } else if lowercasedMessage.contains("experience") || lowercasedMessage.contains("do something") {
                return ConversationalResponse(
                    message: "Experiences are the move honestly. How about:",
                    suggestions: [
                        "Tickets to see that artist or show they've been talking about",
                        "Book a cooking class for something they'd never make themselves",
                        "Spa day - everyone loves a spa day let's be real"
                    ]
                )
            } else if lowercasedMessage.contains("birthday") {
                return ConversationalResponse(
                    message: "Birthday gift! Okay what are they into? Any hobbies or stuff they've mentioned wanting lately?",
                    suggestions: nil
                )
            } else {
                return ConversationalResponse(
                    message: "Got it! So what's the budget situation - are we going all out or keeping it simple?",
                    suggestions: nil
                )
            }

        case .text:
            if lowercasedMessage.contains("apologize") || lowercasedMessage.contains("sorry") || lowercasedMessage.contains("messed up") {
                return ConversationalResponse(
                    message: "Okay so you need to apologize - here are some ways to say it that actually sound genuine:",
                    suggestions: [
                        "Hey, I've been thinking about what happened and I'm sorry. I should've handled that better.",
                        "I owe you an apology. That wasn't cool of me and I want to make it right.",
                        "I'm sorry about what I said. You didn't deserve that and I feel bad about it."
                    ]
                )
            } else if lowercasedMessage.contains("flirt") || lowercasedMessage.contains("cute") || lowercasedMessage.contains("interested") {
                return ConversationalResponse(
                    message: "Ooh okay flirty mode activated:",
                    suggestions: [
                        "Random thought but you've been on my mind all day",
                        "Is it weird that literally everything reminds me of you lately?",
                        "Just saw something that made me think of you and smile. What are you up to?"
                    ]
                )
            } else if lowercasedMessage.contains("check in") || lowercasedMessage.contains("haven't talked") || lowercasedMessage.contains("reach out") {
                return ConversationalResponse(
                    message: "Just reaching out - totally get it. Here are some easy ways to start:",
                    suggestions: [
                        "Hey! Been a minute - how've you been?",
                        "Was just thinking about you, what's new?",
                        "Hey stranger! We need to catch up soon"
                    ]
                )
            } else {
                return ConversationalResponse(
                    message: "What's the vibe you're going for? Like casual and friendly, or more serious, or maybe a little flirty?",
                    suggestions: nil
                )
            }

        default:
            return ConversationalResponse(
                message: "Tell me more about what you need and I'll help figure it out!",
                suggestions: nil
            )
        }
    }

    // MARK: - Mock Chat Replies (for development)

    func generateMockChatReplies(intent: ChatIntent) -> [String] {
        switch intent {
        case .calm:
            return [
                "That sounds really nice. I've been thinking about you too.",
                "I appreciate you sharing that with me. How are you feeling about it?",
                "I hear you. Let's talk more about this when we get a chance."
            ]
        case .flirty:
            return [
                "Well, now you've got my full attention... what are you going to do with it?",
                "I can't stop smiling at this. You always know how to make my day better.",
                "Is it weird that I was just thinking about you too? Great minds..."
            ]
        case .direct:
            return [
                "I want to see you. When are you free this week?",
                "Let's not overthink this. I like talking to you, and I think you like talking to me too.",
                "I appreciate you being straight with me. Here's what I'm thinking..."
            ]
        }
    }

    // MARK: - Mock Suggestions (for development)

    func generateMockSuggestions(category: SuggestionCategory) -> [Suggestion] {
        switch category {
        case .text:
            return [
                Suggestion(
                    title: "Casual Check-in",
                    content: "Hey! Saw this random thing and it reminded me of our chat. Hope you're having a good week!",
                    rationale: "Low-pressure reconnection based on shared interests."
                ),
                Suggestion(
                    title: "Weekend Plans",
                    content: "Any fun plans this weekend? I was thinking we could grab coffee if you're free!",
                    rationale: "Weekends are great for casual meetups."
                ),
                Suggestion(
                    title: "Share Something",
                    content: "Just watched that show you recommended - you were so right! What else should I check out?",
                    rationale: "Shows you value their opinion and creates conversation."
                )
            ]
        case .date:
            return [
                Suggestion(
                    title: "Coffee Date",
                    content: "Try that new café downtown - cozy vibes, perfect for catching up.",
                    rationale: "Low-key setting encourages deeper conversation."
                ),
                Suggestion(
                    title: "Nature Walk",
                    content: "Hit up a local hiking trail or botanical garden for a refreshing change of pace.",
                    rationale: "Being outdoors reduces stress and promotes connection."
                ),
                Suggestion(
                    title: "Game Night",
                    content: "Host a casual board game night - competitive fun brings out personalities!",
                    rationale: "Shared activities create memorable bonding moments."
                )
            ]
        case .gift:
            return [
                Suggestion(
                    title: "Personalized Item",
                    content: "A custom item related to their hobby or interest shows you pay attention.",
                    rationale: "Personal touches make gifts more meaningful."
                ),
                Suggestion(
                    title: "Experience Gift",
                    content: "Concert tickets, cooking class, or spa day - memories over things.",
                    rationale: "Experiences create lasting memories together."
                ),
                Suggestion(
                    title: "Comfort Package",
                    content: "Cozy blanket, their favorite snacks, and a handwritten note.",
                    rationale: "Shows care for their comfort and well-being."
                )
            ]
        default:
            return [
                Suggestion(
                    title: "Thoughtful Gesture",
                    content: "A small, unexpected act of kindness can make their day.",
                    rationale: "Surprise gestures strengthen emotional bonds."
                ),
                Suggestion(
                    title: "Quality Time",
                    content: "Put away phones and have an uninterrupted conversation.",
                    rationale: "Undivided attention is increasingly rare and valuable."
                ),
                Suggestion(
                    title: "Active Listening",
                    content: "Ask about something they mentioned recently and really listen.",
                    rationale: "Remembering details shows you genuinely care."
                )
            ]
        }
    }
}

// MARK: - Request/Response DTOs

struct SuggestionRequest: Codable {
    let personContext: PersonContext
    let category: String
    let location: String?
    let mode: String?
    let userContext: String?
}

struct ChatReplyRequest: Codable {
    let personContext: PersonContext
    let mode: String  // "chat-reply"
    let intent: String  // calm, flirty, direct
    let conversation: String  // pasted conversation text
}

struct VisionTextRequest: Codable {
    let personContext: PersonContext
    let screenshotBase64: String
    let tone: String  // calm, flirty, direct
    let mode: String = "vision-text"
}

struct ConversationalRequest: Codable {
    let personContext: PersonContext
    let category: String
    let conversation: String
    let userMessage: String
    let mode: String  // "conversational"
    let location: String?  // User's city for date suggestions
}

struct ConversationalSuggestionResponse: Codable {
    let message: String
    let suggestions: [String]?
}

struct PersonContext: Codable {
    let name: String
    let relationshipType: String
    let zodiac: String?
    let memories: [String]
    let upcomingDates: [UpcomingDateDTO]
}

struct UpcomingDateDTO: Codable {
    let type: String
    let date: String
}

struct SuggestionResponse: Codable {
    let suggestions: [SuggestionDTO]
}

struct SuggestionDTO: Codable {
    let title: String?
    let content: String
    let rationale: String
    let sourceURL: String?  // For date ideas - link to venue/activity
}

// MARK: - Errors

enum SuggestionServiceError: Error {
    case offline
    case rateLimit
    case serverError

    var localizedDescription: String {
        switch self {
        case .offline: return "You're offline. Connect to get suggestions."
        case .rateLimit: return "Too many requests. Try again in a moment."
        case .serverError: return "Something went wrong. Please try again."
        }
    }
}

