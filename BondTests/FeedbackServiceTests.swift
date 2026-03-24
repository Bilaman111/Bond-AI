//
//  FeedbackServiceTests.swift
//  BondTests
//
//  Unit tests for FeedbackService and error types
//

import Testing
import Foundation
@testable import Bond

struct FeedbackServiceTests {

    // MARK: - Feedback Error Tests

    @Test func feedbackErrorDescriptions() {
        #expect(FeedbackError.offline.localizedDescription == "You're offline. Please check your connection.")
        #expect(FeedbackError.invalidInput.localizedDescription == "Please check your message and try again.")
        #expect(FeedbackError.rateLimit.localizedDescription == "Too many requests. Please try again later.")
        #expect(FeedbackError.serverError.localizedDescription == "Something went wrong. Please try again.")
    }
}

// MARK: - Feedback Request Tests

struct FeedbackRequestTests {

    @Test func feedbackRequestEncoding() throws {
        let request = FeedbackRequest(
            topic: "Bug Report",
            message: "The app crashed when I did X",
            email: "test@example.com",
            appVersion: "1.0.0 (1)",
            deviceInfo: "iPhone, iOS 18.0"
        )

        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(FeedbackRequest.self, from: data)

        #expect(decoded.topic == "Bug Report")
        #expect(decoded.message == "The app crashed when I did X")
        #expect(decoded.email == "test@example.com")
        #expect(decoded.appVersion == "1.0.0 (1)")
        #expect(decoded.deviceInfo == "iPhone, iOS 18.0")
    }

    @Test func feedbackRequestWithNilOptionals() throws {
        let request = FeedbackRequest(
            topic: "Feature Request",
            message: "Please add dark mode",
            email: nil,
            appVersion: nil,
            deviceInfo: nil
        )

        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(FeedbackRequest.self, from: data)

        #expect(decoded.email == nil)
        #expect(decoded.appVersion == nil)
        #expect(decoded.deviceInfo == nil)
    }
}

// MARK: - Feedback Response Tests

struct FeedbackResponseTests {

    @Test func feedbackResponseEncoding() throws {
        let response = FeedbackResponse(
            success: true,
            message: "Feedback received",
            id: "abc-123"
        )

        let data = try JSONEncoder().encode(response)
        let decoded = try JSONDecoder().decode(FeedbackResponse.self, from: data)

        #expect(decoded.success == true)
        #expect(decoded.message == "Feedback received")
        #expect(decoded.id == "abc-123")
    }

    @Test func feedbackResponseWithNilId() throws {
        let response = FeedbackResponse(
            success: false,
            message: "Error occurred",
            id: nil
        )

        let data = try JSONEncoder().encode(response)
        let decoded = try JSONDecoder().decode(FeedbackResponse.self, from: data)

        #expect(decoded.success == false)
        #expect(decoded.id == nil)
    }
}
