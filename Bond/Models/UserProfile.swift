//
//  UserProfile.swift
//  Bond
//
//  User's profile data for personalization
//

import Foundation
import SwiftData
import SwiftUI

@Model
final class UserProfile {
    // MARK: - Properties
    // CloudKit requires default values for all non-optional properties
    var id: UUID = UUID()
    var name: String = ""
    var dateOfBirth: Date?
    var photoData: Data?
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Computed Properties
    var zodiacSign: ZodiacSign {
        guard let dateOfBirth else { return .unknown }
        return ZodiacSign.from(date: dateOfBirth) ?? .unknown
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

    var age: Int? {
        guard let dateOfBirth else { return nil }
        let calendar = Calendar.current
        let now = Date()
        let ageComponents = calendar.dateComponents([.year], from: dateOfBirth, to: now)
        return ageComponents.year
    }

    var formattedBirthday: String? {
        guard let dateOfBirth else { return nil }
        return dateOfBirth.formatted(date: .abbreviated, time: .omitted)
    }

    // MARK: - Initialization
    init(
        name: String,
        dateOfBirth: Date? = nil,
        photoData: Data? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.dateOfBirth = dateOfBirth
        self.photoData = photoData
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    // MARK: - Preview Helper
    static var preview: UserProfile {
        UserProfile(
            name: "Alex Johnson",
            dateOfBirth: Calendar.current.date(from: DateComponents(year: 1995, month: 6, day: 15))
        )
    }
}
