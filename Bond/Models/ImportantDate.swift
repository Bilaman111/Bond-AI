//
//  ImportantDate.swift
//  Bond
//
//  Date tracking with notification system
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class ImportantDate {
    // MARK: - Properties
    // CloudKit requires default values for all non-optional properties
    // Enums are stored as raw values for CloudKit compatibility
    var id: UUID = UUID()
    var dateTypeRaw: String = DateType.custom.rawValue
    var date: Date = Date()
    var label: String?
    var reminderOffsets: [Int] = DateType.defaultReminderOffsets  // Days before: [7, 3, 1, 0]
    var cycleLength: Int?  // For menstrual cycle (default 28)
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Computed Enum Accessor
    var dateType: DateType {
        get { DateType(rawValue: dateTypeRaw) ?? .custom }
        set { dateTypeRaw = newValue.rawValue }
    }

    // MARK: - Relationships
    @Relationship
    var person: Person?

    // MARK: - Computed Properties
    var nextOccurrence: Date? {
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)

        switch dateType {
        case .menstrualCycle:
            // Calculate next cycle date based on cycle length
            guard let cycleLength = cycleLength else { return nil }
            var nextDate = date
            while nextDate < today {
                nextDate = calendar.date(byAdding: .day, value: cycleLength, to: nextDate) ?? nextDate
            }
            return nextDate

        case .birthday, .anniversary, .custom:
            // Annual recurrence
            let year = calendar.component(.year, from: now)
            var components = calendar.dateComponents([.month, .day], from: date)
            components.year = year

            guard let thisYear = calendar.date(from: components) else { return nil }

            if thisYear >= today {
                return thisYear
            } else {
                components.year = year + 1
                return calendar.date(from: components)
            }
        }
    }

    var daysUntil: Int? {
        guard let next = nextOccurrence else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let nextDay = calendar.startOfDay(for: next)
        return calendar.dateComponents([.day], from: today, to: nextDay).day
    }

    var daysUntilText: String {
        guard let days = daysUntil else { return "Unknown" }

        switch days {
        case 0: return "Today"
        case 1: return "Tomorrow"
        case 2...7: return "In \(days) days"
        case 8...30: return "In \(days) days"
        default: return date.formatted(date: .abbreviated, time: .omitted)
        }
    }

    var displayTitle: String {
        switch dateType {
        case .birthday: return "Birthday"
        case .anniversary: return "Anniversary"
        case .custom: return label ?? "Important Date"
        case .menstrualCycle: return "Cycle Start"
        }
    }

    // MARK: - Initialization
    init(
        dateType: DateType,
        date: Date,
        label: String? = nil,
        reminderOffsets: [Int] = DateType.defaultReminderOffsets,
        cycleLength: Int? = nil,
        person: Person? = nil
    ) {
        self.id = UUID()
        self.dateTypeRaw = dateType.rawValue
        self.date = date
        self.label = label
        self.reminderOffsets = reminderOffsets
        self.cycleLength = dateType == .menstrualCycle ? (cycleLength ?? 28) : nil
        self.person = person
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    // MARK: - Preview Helper
    static var preview: ImportantDate {
        ImportantDate(
            dateType: .birthday,
            date: Calendar.current.date(from: DateComponents(year: 2024, month: 11, day: 14))!
        )
    }
}

// MARK: - Date Type
enum DateType: String, Codable, CaseIterable {
    case birthday = "Birthday"
    case anniversary = "Anniversary"
    case custom = "Custom"
    case menstrualCycle = "Menstrual Cycle"

    var displayName: String {
        rawValue
    }

    var icon: String {
        switch self {
        case .birthday: return "birthday.cake.fill"
        case .anniversary: return "heart.circle.fill"
        case .custom: return "calendar.badge.clock"
        case .menstrualCycle: return "drop.fill"
        }
    }

    var color: Color {
        switch self {
        case .birthday: return .bondAccentCoral
        case .anniversary: return .bondAccentPurple
        case .custom: return .bondAccentBlue
        case .menstrualCycle: return .bondAccentCoral
        }
    }

    static let defaultReminderOffsets = [7, 3, 1, 0]  // 7 days, 3 days, 1 day, same day
}

// MARK: - Notification Helpers
extension ImportantDate {
    var notificationIdentifiers: [String] {
        reminderOffsets.map { offset in
            "\(id.uuidString)-\(offset)"
        }
    }

    func notificationDates() -> [(identifier: String, date: Date, offset: Int)] {
        guard let next = nextOccurrence else { return [] }
        let calendar = Calendar.current

        return reminderOffsets.compactMap { offset in
            guard let notifyDate = calendar.date(byAdding: .day, value: -offset, to: next) else {
                return nil
            }

            // Only return future dates
            if notifyDate > Date() {
                return (identifier: "\(id.uuidString)-\(offset)", date: notifyDate, offset: offset)
            }
            return nil
        }
    }

    func notificationTitle(for offset: Int) -> String {
        guard let personName = person?.name else { return displayTitle }

        switch offset {
        case 0: return "\(personName)'s \(displayTitle) is today!"
        case 1: return "\(personName)'s \(displayTitle) is tomorrow"
        case 3: return "\(personName)'s \(displayTitle) in 3 days"
        case 7: return "\(personName)'s \(displayTitle) in 1 week"
        default: return "\(personName)'s \(displayTitle) in \(offset) days"
        }
    }

    func notificationBody(for offset: Int) -> String {
        switch dateType {
        case .birthday:
            return offset == 0 ? "Wish them a happy birthday!" : "Time to plan something special?"
        case .anniversary:
            return offset == 0 ? "Celebrate your milestone!" : "Don't forget to plan ahead."
        case .menstrualCycle:
            return offset == 0 ? "Be supportive today." : "Just a heads up to be extra thoughtful."
        case .custom:
            return "Don't forget this important date."
        }
    }
}
