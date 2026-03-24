//
//  PersonTests.swift
//  BondTests
//
//  Unit tests for Person model validation
//

import Testing
import Foundation
@testable import Bond

struct PersonTests {

    // MARK: - Initialization Tests

    @Test func personInitializesWithRequiredFields() {
        let person = Person(
            name: "John Doe",
            relationshipType: .friend
        )

        #expect(person.name == "John Doe")
        #expect(person.relationshipType == .friend)
        #expect(person.id != UUID())
        #expect(person.memories.isEmpty)
        #expect(person.importantDates.isEmpty)
    }

    @Test func personInitializesWithAllFields() {
        let birthday = Date()
        let photoData = Data([0x00, 0x01, 0x02])

        let person = Person(
            name: "Jane Smith",
            relationshipType: .partner,
            customRelationshipLabel: nil,
            gender: .female,
            birthday: birthday,
            photoData: photoData,
            phoneNumber: "555-1234"
        )

        #expect(person.name == "Jane Smith")
        #expect(person.relationshipType == .partner)
        #expect(person.gender == .female)
        #expect(person.birthday == birthday)
        #expect(person.photoData == photoData)
        #expect(person.phoneNumber == "555-1234")
    }

    // MARK: - Initials Tests

    @Test func initialsFromTwoWordName() {
        let person = Person(name: "John Doe", relationshipType: .friend)
        #expect(person.initials == "JD")
    }

    @Test func initialsFromThreeWordName() {
        let person = Person(name: "Mary Jane Watson", relationshipType: .friend)
        #expect(person.initials == "MJ")
    }

    @Test func initialsFromSingleWordName() {
        let person = Person(name: "Madonna", relationshipType: .friend)
        #expect(person.initials == "MA")
    }

    @Test func initialsFromShortName() {
        let person = Person(name: "Al", relationshipType: .friend)
        #expect(person.initials == "AL")
    }

    @Test func initialsArUppercased() {
        let person = Person(name: "john doe", relationshipType: .friend)
        #expect(person.initials == "JD")
    }

    // MARK: - Relationship Display Name Tests

    @Test func relationshipDisplayNameForStandardType() {
        let person = Person(name: "Test", relationshipType: .partner)
        #expect(person.relationshipDisplayName == "Partner")
    }

    @Test func relationshipDisplayNameForCustomType() {
        let person = Person(
            name: "Test",
            relationshipType: .custom,
            customRelationshipLabel: "Best Friend"
        )
        #expect(person.relationshipDisplayName == "Best Friend")
    }

    @Test func relationshipDisplayNameForCustomTypeWithEmptyLabel() {
        let person = Person(
            name: "Test",
            relationshipType: .custom,
            customRelationshipLabel: ""
        )
        #expect(person.relationshipDisplayName == "Custom")
    }

    @Test func relationshipDisplayNameForCustomTypeWithNilLabel() {
        let person = Person(
            name: "Test",
            relationshipType: .custom,
            customRelationshipLabel: nil
        )
        #expect(person.relationshipDisplayName == "Custom")
    }

    // MARK: - Menstrual Cycle Feature Tests

    @Test func showMenstrualCycleFeaturesForFemalePartner() {
        let person = Person(
            name: "Test",
            relationshipType: .partner,
            gender: .female
        )
        #expect(person.showMenstrualCycleFeatures == true)
    }

    @Test func hideMenstrualCycleFeaturesForMalePartner() {
        let person = Person(
            name: "Test",
            relationshipType: .partner,
            gender: .male
        )
        #expect(person.showMenstrualCycleFeatures == false)
    }

    @Test func hideMenstrualCycleFeaturesForFemaleFriend() {
        let person = Person(
            name: "Test",
            relationshipType: .friend,
            gender: .female
        )
        #expect(person.showMenstrualCycleFeatures == false)
    }

    @Test func hideMenstrualCycleFeaturesForPartnerWithNoGender() {
        let person = Person(
            name: "Test",
            relationshipType: .partner,
            gender: nil
        )
        #expect(person.showMenstrualCycleFeatures == false)
    }
}

// MARK: - Zodiac Sign Tests

struct ZodiacSignTests {

    @Test func zodiacFromBirthdayAries() {
        let date = createDate(month: 4, day: 10)
        #expect(ZodiacSign.from(date: date) == .aries)
    }

    @Test func zodiacFromBirthdayTaurus() {
        let date = createDate(month: 5, day: 5)
        #expect(ZodiacSign.from(date: date) == .taurus)
    }

    @Test func zodiacFromBirthdayGemini() {
        let date = createDate(month: 6, day: 1)
        #expect(ZodiacSign.from(date: date) == .gemini)
    }

    @Test func zodiacFromBirthdayCancer() {
        let date = createDate(month: 7, day: 1)
        #expect(ZodiacSign.from(date: date) == .cancer)
    }

    @Test func zodiacFromBirthdayLeo() {
        let date = createDate(month: 8, day: 1)
        #expect(ZodiacSign.from(date: date) == .leo)
    }

    @Test func zodiacFromBirthdayVirgo() {
        let date = createDate(month: 9, day: 1)
        #expect(ZodiacSign.from(date: date) == .virgo)
    }

    @Test func zodiacFromBirthdayLibra() {
        let date = createDate(month: 10, day: 1)
        #expect(ZodiacSign.from(date: date) == .libra)
    }

    @Test func zodiacFromBirthdayScorpio() {
        let date = createDate(month: 11, day: 1)
        #expect(ZodiacSign.from(date: date) == .scorpio)
    }

    @Test func zodiacFromBirthdaySagittarius() {
        let date = createDate(month: 12, day: 1)
        #expect(ZodiacSign.from(date: date) == .sagittarius)
    }

    @Test func zodiacFromBirthdayCapricorn() {
        let date = createDate(month: 1, day: 10)
        #expect(ZodiacSign.from(date: date) == .capricorn)
    }

    @Test func zodiacFromBirthdayAquarius() {
        let date = createDate(month: 2, day: 1)
        #expect(ZodiacSign.from(date: date) == .aquarius)
    }

    @Test func zodiacFromBirthdayPisces() {
        let date = createDate(month: 3, day: 1)
        #expect(ZodiacSign.from(date: date) == .pisces)
    }

    @Test func zodiacSymbols() {
        #expect(ZodiacSign.aries.symbol == "♈")
        #expect(ZodiacSign.taurus.symbol == "♉")
        #expect(ZodiacSign.gemini.symbol == "♊")
        #expect(ZodiacSign.cancer.symbol == "♋")
        #expect(ZodiacSign.leo.symbol == "♌")
        #expect(ZodiacSign.virgo.symbol == "♍")
        #expect(ZodiacSign.libra.symbol == "♎")
        #expect(ZodiacSign.scorpio.symbol == "♏")
        #expect(ZodiacSign.sagittarius.symbol == "♐")
        #expect(ZodiacSign.capricorn.symbol == "♑")
        #expect(ZodiacSign.aquarius.symbol == "♒")
        #expect(ZodiacSign.pisces.symbol == "♓")
        #expect(ZodiacSign.unknown.symbol == "?")
    }

    @Test func zodiacElements() {
        // Fire signs
        #expect(ZodiacSign.aries.element == "Fire")
        #expect(ZodiacSign.leo.element == "Fire")
        #expect(ZodiacSign.sagittarius.element == "Fire")

        // Earth signs
        #expect(ZodiacSign.taurus.element == "Earth")
        #expect(ZodiacSign.virgo.element == "Earth")
        #expect(ZodiacSign.capricorn.element == "Earth")

        // Air signs
        #expect(ZodiacSign.gemini.element == "Air")
        #expect(ZodiacSign.libra.element == "Air")
        #expect(ZodiacSign.aquarius.element == "Air")

        // Water signs
        #expect(ZodiacSign.cancer.element == "Water")
        #expect(ZodiacSign.scorpio.element == "Water")
        #expect(ZodiacSign.pisces.element == "Water")
    }

    @Test func selectableCasesExcludesUnknown() {
        #expect(!ZodiacSign.selectableCases.contains(.unknown))
        #expect(ZodiacSign.selectableCases.count == 12)
    }

    // MARK: - Helper

    private func createDate(month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = 2000
        components.month = month
        components.day = day
        return Calendar.current.date(from: components)!
    }
}

// MARK: - Relationship Type Tests

struct RelationshipTypeTests {

    @Test func allRelationshipTypesHaveIcons() {
        for type in RelationshipType.allCases {
            #expect(!type.icon.isEmpty)
        }
    }

    @Test func allRelationshipTypesHaveDisplayNames() {
        for type in RelationshipType.allCases {
            #expect(!type.displayName.isEmpty)
        }
    }

    @Test func relationshipTypeDisplayNames() {
        #expect(RelationshipType.partner.displayName == "Partner")
        #expect(RelationshipType.parent.displayName == "Parent")
        #expect(RelationshipType.sibling.displayName == "Sibling")
        #expect(RelationshipType.friend.displayName == "Friend")
        #expect(RelationshipType.coworker.displayName == "Coworker")
        #expect(RelationshipType.mentor.displayName == "Mentor")
        #expect(RelationshipType.other.displayName == "Other")
        #expect(RelationshipType.custom.displayName == "Custom")
    }
}

// MARK: - Gender Tests

struct GenderTests {

    @Test func allGendersHaveDisplayNames() {
        for gender in Gender.allCases {
            #expect(!gender.displayName.isEmpty)
        }
    }

    @Test func allGendersHaveIcons() {
        for gender in Gender.allCases {
            #expect(!gender.icon.isEmpty)
        }
    }
}
