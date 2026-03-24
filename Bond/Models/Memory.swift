//
//  Memory.swift
//  Bond
//
//  Note storage system for relationship context
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class Memory {
    // MARK: - Properties
    // CloudKit requires default values for all non-optional properties
    // Enums are stored as raw values for CloudKit compatibility
    var id: UUID = UUID()
    var typeRaw: String = MemoryType.note.rawValue
    var text: String = ""
    var tags: [String] = []
    var photosData: [Data] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Photo Helpers
    var hasPhotos: Bool { !photosData.isEmpty }
    var photoCount: Int { photosData.count }

    // MARK: - Computed Enum Accessor
    var type: MemoryType {
        get { MemoryType(rawValue: typeRaw) ?? .note }
        set { typeRaw = newValue.rawValue }
    }

    // MARK: - Relationships
    var person: Person?

    // MARK: - Initialization
    init(
        type: MemoryType,
        text: String,
        tags: [String] = [],
        photos: [Data] = [],
        person: Person? = nil
    ) {
        self.id = UUID()
        self.typeRaw = type.rawValue
        self.text = text
        self.tags = tags
        self.photosData = photos
        self.person = person
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    // MARK: - Preview Helper
    static var preview: Memory {
        Memory(
            type: .preference,
            text: "Oat milk latte, extra hot",
            tags: ["coffee", "drinks"]
        )
    }
}

// MARK: - Memory Type
enum MemoryType: String, Codable, CaseIterable {
    case preference = "Preference"
    case note = "Note"
    case giftIdea = "Gift Idea"
    case conversationTopic = "Conversation Topic"

    var displayName: String {
        rawValue
    }

    var icon: String {
        switch self {
        case .preference: return "heart.fill"
        case .note: return "note.text"
        case .giftIdea: return "gift.fill"
        case .conversationTopic: return "bubble.left.and.bubble.right.fill"
        }
    }

    var color: Color {
        switch self {
        case .preference: return .bondAccentCoral
        case .note: return .bondAccentBlue
        case .giftIdea: return .bondAccentPurple
        case .conversationTopic: return .bondAccentTeal
        }
    }
}

// MARK: - Predefined Tags
extension Memory {
    static let predefinedTags = [
        "food",
        "drinks",
        "music",
        "movies",
        "books",
        "travel",
        "sports",
        "hobbies",
        "work",
        "family",
        "health",
        "style"
    ]
}
