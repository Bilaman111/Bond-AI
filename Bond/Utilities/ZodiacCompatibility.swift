//
//  ZodiacCompatibility.swift
//  Bond
//
//  Zodiac compatibility calculations and bond nurturing tips
//

import Foundation

// MARK: - Compatibility Level

enum CompatibilityLevel: String {
    case veryHigh = "Very High"
    case high = "High"
    case good = "Good"
    case moderate = "Moderate"

    var emoji: String {
        switch self {
        case .veryHigh: return "✨"
        case .high: return "💫"
        case .good: return "🌟"
        case .moderate: return "⭐"
        }
    }

    var color: String {
        switch self {
        case .veryHigh: return "bondAccentTeal"
        case .high: return "bondAccentBlue"
        case .good: return "bondAccentPurple"
        case .moderate: return "bondAccentCoral"
        }
    }
}

// MARK: - Zodiac Compatibility

struct ZodiacCompatibility {

    // MARK: - Element Helpers

    private static func element(for sign: ZodiacSign) -> String {
        sign.element
    }

    private static func sortedElements(_ e1: String, _ e2: String) -> (String, String) {
        let order = ["Fire", "Earth", "Air", "Water"]
        let idx1 = order.firstIndex(of: e1) ?? 0
        let idx2 = order.firstIndex(of: e2) ?? 0
        return idx1 <= idx2 ? (e1, e2) : (e2, e1)
    }

    // MARK: - Compatibility Level

    static func compatibilityLevel(between sign1: ZodiacSign, and sign2: ZodiacSign) -> CompatibilityLevel {
        let e1 = element(for: sign1)
        let e2 = element(for: sign2)

        // Same element = very high
        if e1 == e2 {
            return .veryHigh
        }

        // Complementary pairs = high
        let (sorted1, sorted2) = sortedElements(e1, e2)
        let complementary = [
            ("Air", "Fire"),   // Air fuels fire
            ("Earth", "Water") // Earth contains water
        ]

        for (a, b) in complementary {
            if sorted1 == a && sorted2 == b {
                return .high
            }
        }

        // Everything else = good to moderate
        let challenging = [
            ("Fire", "Water"),  // Steam - can be tense
            ("Earth", "Air")    // Different speeds
        ]

        for (a, b) in challenging {
            if sorted1 == a && sorted2 == b {
                return .moderate
            }
        }

        return .good
    }

    // MARK: - Element Pairing Title

    static func elementPairingTitle(between sign1: ZodiacSign, and sign2: ZodiacSign) -> String {
        let e1 = element(for: sign1)
        let e2 = element(for: sign2)

        if e1 == e2 {
            return "\(elementEmoji(e1)) \(e1) + \(e1) = Dynamic Duo"
        }

        let (sorted1, sorted2) = sortedElements(e1, e2)

        switch (sorted1, sorted2) {
        case ("Air", "Fire"):
            return "\(elementEmoji(e1)) + \(elementEmoji(e2)) = Sparks Fly"
        case ("Earth", "Water"):
            return "\(elementEmoji(e1)) + \(elementEmoji(e2)) = Deep Roots"
        case ("Fire", "Water"):
            return "\(elementEmoji(e1)) + \(elementEmoji(e2)) = Steam & Balance"
        case ("Fire", "Earth"):
            return "\(elementEmoji(e1)) + \(elementEmoji(e2)) = Grounded Energy"
        case ("Earth", "Air"):
            return "\(elementEmoji(e1)) + \(elementEmoji(e2)) = Fresh Perspectives"
        case ("Air", "Water"):
            return "\(elementEmoji(e1)) + \(elementEmoji(e2)) = Thoughtful Depths"
        default:
            return "\(elementEmoji(e1)) + \(elementEmoji(e2))"
        }
    }

    private static func elementEmoji(_ element: String) -> String {
        switch element {
        case "Fire": return "🔥"
        case "Earth": return "🌍"
        case "Air": return "💨"
        case "Water": return "💧"
        default: return "✨"
        }
    }

    // MARK: - Compatibility Description

    static func compatibilityDescription(between sign1: ZodiacSign, and sign2: ZodiacSign, relationship: RelationshipType) -> String {
        let e1 = element(for: sign1)
        let e2 = element(for: sign2)

        // Same element descriptions
        if e1 == e2 {
            return sameElementDescription(e1, relationship: relationship)
        }

        // Mixed element descriptions
        let (sorted1, sorted2) = sortedElements(e1, e2)
        return mixedElementDescription(sorted1, sorted2, relationship: relationship)
    }

    private static func sameElementDescription(_ element: String, relationship: RelationshipType) -> String {
        switch element {
        case "Fire":
            return "Two fire signs together bring passion and energy to your \(relationship.bondWord). You naturally understand each other's drive and enthusiasm, creating an exciting dynamic full of motivation and mutual encouragement."
        case "Earth":
            return "Two earth signs create a deeply stable and reliable \(relationship.bondWord). You share practical values and appreciate consistency, building trust through dependable actions and shared long-term goals."
        case "Air":
            return "Two air signs enjoy endless mental stimulation in your \(relationship.bondWord). You connect through ideas, conversations, and shared curiosity, keeping things fresh and intellectually engaging."
        case "Water":
            return "Two water signs share profound emotional understanding in your \(relationship.bondWord). You intuitively sense each other's feelings and create a safe space for vulnerability and deep connection."
        default:
            return "You share a natural understanding that strengthens your bond."
        }
    }

    private static func mixedElementDescription(_ e1: String, _ e2: String, relationship: RelationshipType) -> String {
        switch (e1, e2) {
        case ("Air", "Fire"):
            return "Air fuels fire in the best way. Your \(relationship.bondWord) thrives on shared enthusiasm and big ideas. One inspires with vision while the other fans the flames of possibility."
        case ("Earth", "Water"):
            return "Earth and water create fertile ground for growth. Your \(relationship.bondWord) is nurturing and deeply supportive, with stability meeting emotional depth in a complementary way."
        case ("Fire", "Water"):
            return "Fire and water create steam - intense and transformative. Your \(relationship.bondWord) balances passion with depth, teaching each other valuable lessons about emotion and action."
        case ("Fire", "Earth"):
            return "Fire and earth balance excitement with stability. Your \(relationship.bondWord) combines enthusiasm with practicality, helping each other stay grounded while pursuing dreams."
        case ("Earth", "Air"):
            return "Earth and air bring different gifts. Your \(relationship.bondWord) benefits from fresh perspectives meeting practical wisdom, creating space for both innovation and follow-through."
        case ("Air", "Water"):
            return "Air and water blend thought with feeling. Your \(relationship.bondWord) combines intellectual curiosity with emotional intelligence, helping each other articulate feelings and add depth to ideas."
        default:
            return "Your unique combination brings special strengths to your \(relationship.bondWord)."
        }
    }

    // MARK: - Bond Tips

    static func bondTips(userSign: ZodiacSign, personSign: ZodiacSign, relationship: RelationshipType) -> [String] {
        let e1 = element(for: userSign)
        let e2 = element(for: personSign)

        // Same element tips
        if e1 == e2 {
            return sameElementTips(e1, relationship: relationship)
        }

        // Mixed element tips
        let (sorted1, sorted2) = sortedElements(e1, e2)
        return mixedElementTips(sorted1, sorted2, relationship: relationship)
    }

    private static func sameElementTips(_ element: String, relationship: RelationshipType) -> [String] {
        switch element {
        case "Fire":
            return [
                "Celebrate each other's wins enthusiastically",
                "Give space during heated moments - you both need to cool down",
                "Plan adventures and spontaneous activities together",
                "Channel competitive energy into shared goals"
            ]
        case "Earth":
            return [
                "Create meaningful traditions together",
                "Show love through practical gestures and reliability",
                "Push each other to try new things occasionally",
                "Build long-term goals as a team"
            ]
        case "Air":
            return [
                "Keep conversations flowing with new topics and ideas",
                "Give each other freedom to explore independently",
                "Stay grounded by turning talk into action sometimes",
                "Celebrate intellectual curiosity together"
            ]
        case "Water":
            return [
                "Create rituals that strengthen your emotional bond",
                "Be each other's safe space for vulnerability",
                "Lift each other up when moods get heavy",
                "Honor each other's emotional needs and sensitivities"
            ]
        default:
            return [
                "Appreciate your natural understanding",
                "Build on your shared strengths",
                "Support each other through challenges"
            ]
        }
    }

    private static func mixedElementTips(_ e1: String, _ e2: String, relationship: RelationshipType) -> [String] {
        switch (e1, e2) {
        case ("Air", "Fire"):
            return [
                "Share ideas freely - they'll inspire action",
                "Keep conversations lively and varied",
                "Support each other's independence",
                "Dream big together, then make it happen"
            ]
        case ("Earth", "Water"):
            return [
                "Create a safe emotional space together",
                "Earth: be patient with emotional processing",
                "Water: appreciate practical expressions of love",
                "Invest in home comforts you both enjoy"
            ]
        case ("Fire", "Water"):
            return [
                "Balance passion with emotional awareness",
                "Practice patience during different energy levels",
                "Let intuition guide important decisions",
                "Encourage each other - fire motivates, water comforts"
            ]
        case ("Fire", "Earth"):
            return [
                "Earth: help follow through on exciting ideas",
                "Fire: bring spontaneity to routines",
                "Appreciate your different paces",
                "Build something lasting together"
            ]
        case ("Earth", "Air"):
            return [
                "Earth: stay open to new perspectives",
                "Air: appreciate practical wisdom",
                "Balance planning with spontaneity",
                "Respect different communication styles"
            ]
        case ("Air", "Water"):
            return [
                "Help each other articulate feelings and thoughts",
                "Be patient with different processing speeds",
                "Balance logical thinking with emotional depth",
                "Create space for both conversation and quiet connection"
            ]
        default:
            return [
                "Appreciate what makes each of you unique",
                "Learn from your differences",
                "Build on your complementary strengths"
            ]
        }
    }
}

// MARK: - RelationshipType Extension

extension RelationshipType {
    var bondWord: String {
        switch self {
        case .partner: return "relationship"
        case .parent: return "bond"
        case .sibling: return "sibling bond"
        case .friend: return "friendship"
        case .coworker: return "working relationship"
        case .mentor: return "connection"
        case .other, .custom: return "relationship"
        }
    }
}
