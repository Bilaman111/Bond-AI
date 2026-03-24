//
//  Person.swift
//  Bond
//
//  Core entity for relationship profiles
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class Person {
    // MARK: - Properties
    // CloudKit requires default values for all non-optional properties
    // Enums are stored as raw values for CloudKit compatibility
    var id: UUID = UUID()
    var name: String = ""
    var relationshipTypeRaw: String = RelationshipType.friend.rawValue
    var customRelationshipLabel: String?  // For custom relationship types
    var genderRaw: String?
    var birthday: Date?
    var photoData: Data?
    var phoneNumber: String?
    var manualZodiacSignRaw: String?  // For when birthday is unknown
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Computed Enum Accessors
    var relationshipType: RelationshipType {
        get { RelationshipType(rawValue: relationshipTypeRaw) ?? .friend }
        set { relationshipTypeRaw = newValue.rawValue }
    }

    var gender: Gender? {
        get { genderRaw.flatMap { Gender(rawValue: $0) } }
        set { genderRaw = newValue?.rawValue }
    }

    var manualZodiacSign: ZodiacSign? {
        get { manualZodiacSignRaw.flatMap { ZodiacSign(rawValue: $0) } }
        set { manualZodiacSignRaw = newValue?.rawValue }
    }

    // MARK: - Relationships
    @Relationship(deleteRule: .cascade)
    var memories: [Memory] = []

    @Relationship(deleteRule: .cascade)
    var importantDates: [ImportantDate] = []

    // MARK: - Computed Properties
    var zodiacSign: ZodiacSign {
        // If birthday exists, derive from it
        if let birthday {
            return ZodiacSign.from(date: birthday) ?? .unknown
        }
        // Otherwise use manual selection or unknown
        return manualZodiacSign ?? .unknown
    }

    var initials: String {
        let components = name.split(separator: " ")
        if components.count >= 2 {
            let first = components[0].prefix(1)
            let last = components[1].prefix(1)
            return "\(first)\(last)".uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }

    var relationshipDisplayName: String {
        if relationshipType == .custom, let customLabel = customRelationshipLabel, !customLabel.isEmpty {
            return customLabel
        }
        return relationshipType.displayName
    }

    /// Returns true if menstrual cycle features should be available for this person
    var showMenstrualCycleFeatures: Bool {
        relationshipType == .partner && gender == .female
    }

    /// Returns the birthday ImportantDate from importantDates if it exists
    /// This looks up existing objects instead of creating new ones (performance optimization)
    var birthdayImportantDate: ImportantDate? {
        importantDates.first { $0.dateType == .birthday }
    }

    /// Ensures exactly one birthday ImportantDate exists in importantDates
    /// Also removes any duplicates that may exist
    func ensureBirthdayImportantDate() {
        // Find all birthday ImportantDates
        let birthdayDates = importantDates.filter { $0.dateType == .birthday }

        // If no birthday on person, remove any birthday ImportantDates
        guard let birthday = birthday else {
            for date in birthdayDates {
                importantDates.removeAll { $0.id == date.id }
            }
            return
        }

        // Keep the first one and remove duplicates
        if birthdayDates.count > 1 {
            // Keep first, remove rest
            for date in birthdayDates.dropFirst() {
                importantDates.removeAll { $0.id == date.id }
            }
        }

        // Check if birthday ImportantDate already exists
        if let existing = birthdayImportantDate {
            // Update the date if it changed
            if existing.date != birthday {
                existing.date = birthday
                existing.updatedAt = Date()
            }
            return
        }

        // Create new birthday ImportantDate only if none exists
        let birthdayDate = ImportantDate(dateType: .birthday, date: birthday, person: self)
        importantDates.append(birthdayDate)
    }

    /// Calculates next birthday occurrence date
    var nextBirthdayOccurrence: Date? {
        guard let birthday = birthday else { return nil }
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)
        let year = calendar.component(.year, from: now)

        var components = calendar.dateComponents([.month, .day], from: birthday)
        components.year = year

        guard let thisYear = calendar.date(from: components) else { return nil }

        if thisYear >= today {
            return thisYear
        } else {
            components.year = year + 1
            return calendar.date(from: components)
        }
    }

    var upcomingDate: ImportantDate? {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // Collect all upcoming dates with their next occurrence
        var candidates: [(date: ImportantDate, nextOccurrence: Date)] = []

        // Add all important dates including birthday
        for date in importantDates {
            if let nextOccurrence = date.nextOccurrence, nextOccurrence >= today {
                candidates.append((date, nextOccurrence))
            }
        }

        // Sort by next occurrence and return closest
        return candidates
            .sorted { $0.nextOccurrence < $1.nextOccurrence }
            .first?.date
    }

    // MARK: - Initialization
    init(
        name: String,
        relationshipType: RelationshipType,
        customRelationshipLabel: String? = nil,
        gender: Gender? = nil,
        birthday: Date? = nil,
        photoData: Data? = nil,
        phoneNumber: String? = nil,
        manualZodiacSign: ZodiacSign? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.relationshipTypeRaw = relationshipType.rawValue
        self.customRelationshipLabel = customRelationshipLabel
        self.genderRaw = gender?.rawValue
        self.birthday = birthday
        self.photoData = photoData
        self.phoneNumber = phoneNumber
        self.manualZodiacSignRaw = manualZodiacSign?.rawValue
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    // MARK: - Preview Helper
    static var preview: Person {
        let person = Person(
            name: "Sarah Jenkins",
            relationshipType: .friend,
            birthday: Calendar.current.date(from: DateComponents(year: 1996, month: 11, day: 14))
        )
        return person
    }
}

// MARK: - Gender
enum Gender: String, Codable, CaseIterable {
    case female = "Female"
    case male = "Male"
    case nonbinary = "Nonbinary"
    case declineToState = "Decline to state"

    var displayName: String {
        rawValue
    }

    var icon: String {
        switch self {
        case .female: return "figure.stand.dress"
        case .male: return "figure.stand"
        case .nonbinary: return "figure.wave"
        case .declineToState: return "person.fill.questionmark"
        }
    }
}

// MARK: - Relationship Type
enum RelationshipType: String, Codable, CaseIterable {
    case partner = "Partner"
    case parent = "Parent"
    case sibling = "Sibling"
    case friend = "Friend"
    case coworker = "Coworker"
    case mentor = "Mentor"
    case other = "Other"
    case custom = "Custom"

    var displayName: String {
        rawValue
    }

    var icon: String {
        switch self {
        case .partner: return "heart.circle.fill"
        case .parent: return "figure.2.and.child.holdinghands"
        case .sibling: return "person.2.fill"
        case .friend: return "person.fill"
        case .coworker: return "briefcase.fill"
        case .mentor: return "graduationcap.fill"
        case .other: return "person.crop.circle"
        case .custom: return "pencil.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .partner: return .bondAccentCoral
        case .parent, .sibling: return .bondAccentCoral
        case .friend: return .bondAccentPurple
        case .coworker: return .bondAccentTeal
        case .mentor: return .bondAccentBlue
        case .other, .custom: return .bondTextSecondary
        }
    }
}

// MARK: - Zodiac Sign
enum ZodiacSign: String, CaseIterable, Codable {
    case aries = "Aries"
    case taurus = "Taurus"
    case gemini = "Gemini"
    case cancer = "Cancer"
    case leo = "Leo"
    case virgo = "Virgo"
    case libra = "Libra"
    case scorpio = "Scorpio"
    case sagittarius = "Sagittarius"
    case capricorn = "Capricorn"
    case aquarius = "Aquarius"
    case pisces = "Pisces"
    case unknown = "Unknown"

    // Cases to show in pickers (excludes unknown)
    static var selectableCases: [ZodiacSign] {
        allCases.filter { $0 != .unknown }
    }

    var symbol: String {
        switch self {
        case .aries: return "♈"
        case .taurus: return "♉"
        case .gemini: return "♊"
        case .cancer: return "♋"
        case .leo: return "♌"
        case .virgo: return "♍"
        case .libra: return "♎"
        case .scorpio: return "♏"
        case .sagittarius: return "♐"
        case .capricorn: return "♑"
        case .aquarius: return "♒"
        case .pisces: return "♓"
        case .unknown: return "?"
        }
    }

    var element: String {
        switch self {
        case .aries, .leo, .sagittarius: return "Fire"
        case .taurus, .virgo, .capricorn: return "Earth"
        case .gemini, .libra, .aquarius: return "Air"
        case .cancer, .scorpio, .pisces: return "Water"
        case .unknown: return "Unknown"
        }
    }

    var personalityTrait: String {
        switch self {
        case .aries: return "Bold and ambitious"
        case .taurus: return "Reliable and devoted"
        case .gemini: return "Curious and adaptable"
        case .cancer: return "Nurturing and intuitive"
        case .leo: return "Confident and generous"
        case .virgo: return "Thoughtful and analytical"
        case .libra: return "Harmonious and diplomatic"
        case .scorpio: return "Passionate and determined"
        case .sagittarius: return "Adventurous and optimistic"
        case .capricorn: return "Disciplined and responsible"
        case .aquarius: return "Independent and original"
        case .pisces: return "Compassionate and creative"
        case .unknown: return "Mysterious and unique"
        }
    }

    static func from(date: Date) -> ZodiacSign? {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)

        switch (month, day) {
        case (3, 21...31), (4, 1...19): return .aries
        case (4, 20...30), (5, 1...20): return .taurus
        case (5, 21...31), (6, 1...20): return .gemini
        case (6, 21...30), (7, 1...22): return .cancer
        case (7, 23...31), (8, 1...22): return .leo
        case (8, 23...31), (9, 1...22): return .virgo
        case (9, 23...30), (10, 1...22): return .libra
        case (10, 23...31), (11, 1...21): return .scorpio
        case (11, 22...30), (12, 1...21): return .sagittarius
        case (12, 22...31), (1, 1...19): return .capricorn
        case (1, 20...31), (2, 1...18): return .aquarius
        case (2, 19...29), (3, 1...20): return .pisces
        default: return nil
        }
    }
}
