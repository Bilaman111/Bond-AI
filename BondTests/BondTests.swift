//
//  BondTests.swift
//  BondTests
//
//  Created by Bila on 2025-12-24.
//

import Testing
@testable import Bond

// This file serves as the test suite entry point.
// Individual test files:
// - PersonTests.swift - Person model, ZodiacSign, RelationshipType, Gender tests
// - SuggestionServiceTests.swift - SuggestionService, mock data, error handling
// - PremiumManagerTests.swift - Premium features, subscription types, feature gating
// - FeedbackServiceTests.swift - FeedbackService, request/response encoding
// - ChatIntentTests.swift - ChatIntent enum tests
// - ErrorHandlingTests.swift - Error handling, AppError, BondError, CrashLog tests

struct BondTests {

    @Test func appCompiles() async throws {
        // Basic sanity check that the app target compiles
        #expect(true)
    }

}
