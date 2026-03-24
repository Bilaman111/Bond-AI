//
//  AIPromptTemplate.swift
//  Bond
//
//  AI prompt templates for generating relationship suggestions
//

import Foundation

struct AIPromptTemplate {

    // MARK: - System Prompt

    static let systemPrompt = """
    You are a thoughtful relationship assistant helping users maintain meaningful connections.
    Your suggestions should be:
    - Calm and confident in tone
    - Natural and not cringe or overly enthusiastic
    - Personalized based on the provided context
    - Actionable and specific

    Always return exactly 3 suggestions in JSON format.
    Each suggestion must have: content (the main suggestion text), rationale (why this fits), and optionally a title.

    Response format:
    {
        "suggestions": [
            {
                "title": "Optional Title",
                "content": "The actual suggestion text",
                "rationale": "Brief explanation of why this fits the relationship"
            }
        ]
    }
    """

    // MARK: - Category Prompts

    static func prompt(for category: SuggestionCategory, context: PersonContext) -> String {
        let baseContext = buildContextString(context)

        switch category {
        case .text:
            return """
            \(baseContext)

            Generate 3 text message suggestions for reaching out to this person.
            Focus on:
            - Low-pressure check-ins
            - References to shared interests or past conversations
            - Natural, conversational tone
            - Not too formal, not too casual

            The messages should feel genuine and thoughtful, not generic.
            """

        case .date:
            return """
            \(baseContext)

            Suggest 3 date or hangout ideas for this person.
            Consider:
            - Their interests and preferences (from memories)
            - The nature of the relationship
            - Activities that encourage connection
            - Both low-key and more adventurous options

            Make suggestions specific and actionable.
            """

        case .gift:
            return """
            \(baseContext)

            Suggest 3 thoughtful gift ideas for this person.
            Consider:
            - Their preferences and interests (from memories)
            - Upcoming dates or occasions
            - The relationship type
            - A mix of price points

            Focus on meaningful gifts over generic ones.
            """

        case .periodCare:
            return """
            \(baseContext)

            This person is in or approaching their menstrual period.
            Suggest 3 supportive gestures or messages.
            Focus on:
            - Comfort and care
            - Thoughtful, not patronizing
            - Practical support
            - Emotional understanding

            Be sensitive and genuine.
            """
        }
    }

    // MARK: - Build Context String

    private static func buildContextString(_ context: PersonContext) -> String {
        var parts: [String] = []

        parts.append("Person: \(context.name)")
        parts.append("Relationship: \(context.relationshipType)")

        if let zodiac = context.zodiac {
            parts.append("Zodiac: \(zodiac)")
        }

        if !context.memories.isEmpty {
            let memoriesString = context.memories.prefix(5).joined(separator: "; ")
            parts.append("What you know about them: \(memoriesString)")
        }

        if !context.upcomingDates.isEmpty {
            let datesString = context.upcomingDates.map { "\($0.type) on \($0.date)" }.joined(separator: ", ")
            parts.append("Upcoming dates: \(datesString)")
        }

        return """
        Context:
        \(parts.joined(separator: "\n"))
        """
    }

    // MARK: - Tone Guidelines

    static let toneGuidelines = """
    Tone Guidelines:
    - DO: "Take a moment to add someone special" (calm)
    - DO: "We'll remind you when it matters" (confident)
    - DON'T: "Slay your relationship game!" (cringe)
    - DON'T: "Record inserted successfully" (robotic)
    - DO: "You've got this" (supportive)
    """
}
