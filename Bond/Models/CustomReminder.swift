//
//  CustomReminder.swift
//  Bond
//
//  Custom recurring reminders with flexible scheduling
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class CustomReminder {
    // MARK: - Properties
    var id: UUID = UUID()
    var title: String = ""
    var note: String?
    var recurrenceTypeRaw: String = RecurrenceType.everyXDays.rawValue
    var recurrenceInterval: Int = 3  // For "every X days"
    var selectedWeekdays: [Int] = []  // 1=Sunday, 2=Monday, etc.
    var startDate: Date = Date()
    var lastCompletedDate: Date?
    var isActive: Bool = true
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Computed Enum Accessor
    var recurrenceType: RecurrenceType {
        get { RecurrenceType(rawValue: recurrenceTypeRaw) ?? .everyXDays }
        set { recurrenceTypeRaw = newValue.rawValue }
    }

    // MARK: - Computed Properties
    var nextOccurrence: Date? {
        guard isActive else { return nil }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let baseDate = calendar.startOfDay(for: lastCompletedDate ?? startDate)

        switch recurrenceType {
        case .oneTime:
            // One-time reminder: return the start date if it's today or in the future
            // If already completed, return nil
            if lastCompletedDate != nil {
                return nil
            }
            let reminderDate = calendar.startOfDay(for: startDate)
            return reminderDate >= today ? reminderDate : nil

        case .daily:
            // Next day after base date, or today if base is in past
            guard var next = calendar.date(byAdding: .day, value: 1, to: baseDate) else { return nil }
            if next < today {
                next = today
            }
            return next

        case .everyXDays:
            var next = baseDate
            while next <= today {
                guard let nextDate = calendar.date(byAdding: .day, value: recurrenceInterval, to: next) else { return nil }
                next = nextDate
            }
            return next

        case .weekly:
            guard var next = calendar.date(byAdding: .weekOfYear, value: 1, to: baseDate) else { return nil }
            while next <= today {
                guard let nextDate = calendar.date(byAdding: .weekOfYear, value: 1, to: next) else { return nil }
                next = nextDate
            }
            return next

        case .biweekly:
            guard var next = calendar.date(byAdding: .weekOfYear, value: 2, to: baseDate) else { return nil }
            while next <= today {
                guard let nextDate = calendar.date(byAdding: .weekOfYear, value: 2, to: next) else { return nil }
                next = nextDate
            }
            return next

        case .monthly:
            guard var next = calendar.date(byAdding: .month, value: 1, to: baseDate) else { return nil }
            while next <= today {
                guard let nextDate = calendar.date(byAdding: .month, value: 1, to: next) else { return nil }
                next = nextDate
            }
            return next

        case .specificWeekdays:
            guard !selectedWeekdays.isEmpty else { return nil }

            // Find the next matching weekday starting from tomorrow
            guard var next = calendar.date(byAdding: .day, value: 1, to: today) else { return nil }
            for _ in 0..<8 {
                let weekday = calendar.component(.weekday, from: next)
                if selectedWeekdays.contains(weekday) {
                    return next
                }
                guard let nextDate = calendar.date(byAdding: .day, value: 1, to: next) else { return nil }
                next = nextDate
            }
            return nil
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
        default: return nextOccurrence?.formatted(date: .abbreviated, time: .omitted) ?? "Unknown"
        }
    }

    var recurrenceDescription: String {
        switch recurrenceType {
        case .oneTime:
            return startDate.formatted(date: .abbreviated, time: .omitted)
        case .daily:
            return "Every day"
        case .everyXDays:
            return recurrenceInterval == 1 ? "Every day" : "Every \(recurrenceInterval) days"
        case .weekly:
            return "Every week"
        case .biweekly:
            return "Every 2 weeks"
        case .monthly:
            return "Every month"
        case .specificWeekdays:
            return formatWeekdays()
        }
    }

    private func formatWeekdays() -> String {
        guard !selectedWeekdays.isEmpty else { return "Select days" }

        let daySymbols = Calendar.current.shortWeekdaySymbols
        let sortedDays = selectedWeekdays.sorted()
        let dayNames = sortedDays.compactMap { weekday -> String? in
            guard weekday >= 1 && weekday <= 7 else { return nil }
            return daySymbols[weekday - 1]
        }

        if dayNames.count <= 3 {
            return dayNames.joined(separator: ", ")
        } else {
            return "\(dayNames.count) days/week"
        }
    }

    // MARK: - Initialization
    init(
        title: String,
        note: String? = nil,
        recurrenceType: RecurrenceType = .everyXDays,
        recurrenceInterval: Int = 3,
        selectedWeekdays: [Int] = [],
        startDate: Date = Date()
    ) {
        self.id = UUID()
        self.title = title
        self.note = note
        self.recurrenceTypeRaw = recurrenceType.rawValue
        self.recurrenceInterval = recurrenceInterval
        self.selectedWeekdays = selectedWeekdays
        self.startDate = startDate
        self.isActive = true
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    // MARK: - Actions
    func markCompleted() {
        lastCompletedDate = Date()
        updatedAt = Date()
    }

    // MARK: - Preview Helper
    static var preview: CustomReminder {
        CustomReminder(
            title: "Call Mum",
            recurrenceType: .everyXDays,
            recurrenceInterval: 3
        )
    }
}

// MARK: - Recurrence Type
enum RecurrenceType: String, Codable, CaseIterable {
    case oneTime = "One-time"
    case daily = "Daily"
    case everyXDays = "Every X Days"
    case weekly = "Weekly"
    case biweekly = "Bi-weekly"
    case monthly = "Monthly"
    case specificWeekdays = "Specific Days"

    var displayName: String {
        switch self {
        case .oneTime: return "One-time"
        case .daily: return "Daily"
        case .everyXDays: return "Custom"
        case .weekly: return "Weekly"
        case .biweekly: return "Bi-weekly"
        case .monthly: return "Monthly"
        case .specificWeekdays: return "Specific Days"
        }
    }

    var icon: String {
        switch self {
        case .oneTime: return "1.circle.fill"
        case .daily: return "sun.max.fill"
        case .everyXDays: return "repeat"
        case .weekly: return "calendar.badge.clock"
        case .biweekly: return "calendar"
        case .monthly: return "calendar.circle"
        case .specificWeekdays: return "calendar.day.timeline.left"
        }
    }

    var color: Color {
        .bondAccentTeal
    }
}

// MARK: - Notification Helpers
extension CustomReminder {
    var notificationIdentifier: String {
        "\(id.uuidString)-reminder"
    }

    func notificationDate() -> Date? {
        nextOccurrence
    }

    var notificationTitle: String {
        title
    }

    var notificationBody: String {
        if let note = note, !note.isEmpty {
            return note
        }
        return recurrenceDescription
    }
}
