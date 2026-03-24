//
//  ErrorHandlingTests.swift
//  BondTests
//
//  Unit tests for error handling utilities
//

import Testing
import Foundation
@testable import Bond

struct ErrorHandlingTests {

    // MARK: - BondError Tests

    @Test func bondErrorDescriptions() {
        #expect(BondError.network("Connection failed").errorDescription == "Network Error: Connection failed")
        #expect(BondError.data("Parse error").errorDescription == "Data Error: Parse error")
        #expect(BondError.auth("Invalid token").errorDescription == "Auth Error: Invalid token")
        #expect(BondError.subscription("Expired").errorDescription == "Subscription Error: Expired")
        #expect(BondError.sync("Conflict").errorDescription == "Sync Error: Conflict")
        #expect(BondError.custom("Custom message").errorDescription == "Custom message")
    }

    // MARK: - AppError Tests

    @Test func appErrorInitialization() {
        let error = AppError(
            title: "Test Error",
            message: "Something went wrong",
            isRetryable: true
        )

        #expect(error.title == "Test Error")
        #expect(error.message == "Something went wrong")
        #expect(error.isRetryable == true)
        #expect(error.retryAction == nil)
    }

    @Test func appErrorWithDefaultTitle() {
        let error = AppError(message: "Test message", isRetryable: false)

        #expect(error.title == "Error")
        #expect(error.message == "Test message")
    }

    @Test func appErrorFromSuggestionServiceError() {
        let suggestionError = SuggestionServiceError.serverError
        let appError = AppError(from: suggestionError)

        #expect(appError.title == "Suggestion Error")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromFeedbackError() {
        let feedbackError = FeedbackError.serverError
        let appError = AppError(from: feedbackError)

        #expect(appError.title == "Feedback Error")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromBondError() {
        let bondError = BondError.network("Connection lost")
        let appError = AppError(from: bondError)

        #expect(appError.title == "Error")
        #expect(appError.isRetryable == false)
    }

    @Test func appErrorFromURLErrorNoInternet() {
        let urlError = URLError(.notConnectedToInternet)
        let appError = AppError(from: urlError)

        #expect(appError.title == "Connection Error")
        #expect(appError.message == "No internet connection. Please check your network and try again.")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromURLErrorTimeout() {
        let urlError = URLError(.timedOut)
        let appError = AppError(from: urlError)

        #expect(appError.title == "Connection Error")
        #expect(appError.message == "The request timed out. Please try again.")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromURLErrorCannotFindHost() {
        let urlError = URLError(.cannotFindHost)
        let appError = AppError(from: urlError)

        #expect(appError.title == "Connection Error")
        #expect(appError.message == "Unable to connect to the server. Please try again later.")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromURLErrorCannotConnectToHost() {
        let urlError = URLError(.cannotConnectToHost)
        let appError = AppError(from: urlError)

        #expect(appError.title == "Connection Error")
        #expect(appError.message == "Unable to connect to the server. Please try again later.")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromGenericURLError() {
        let urlError = URLError(.badServerResponse)
        let appError = AppError(from: urlError)

        #expect(appError.title == "Connection Error")
        #expect(appError.message == "A network error occurred. Please try again.")
        #expect(appError.isRetryable == true)
    }

    @Test func appErrorFromGenericError() {
        struct CustomError: Error {}
        let error = CustomError()
        let appError = AppError(from: error)

        #expect(appError.title == "Error")
        #expect(appError.isRetryable == false)
    }

    @Test func appErrorWithContext() {
        struct CustomError: Error {}
        let error = CustomError()
        let appError = AppError(from: error, context: "Loading data")

        #expect(appError.title == "Loading data")
    }

    // MARK: - AppError Identifiable Tests

    @Test func appErrorHasUniqueId() {
        let error1 = AppError(message: "Error 1", isRetryable: false)
        let error2 = AppError(message: "Error 2", isRetryable: false)

        #expect(error1.id != error2.id)
    }
}

// MARK: - CrashLog Tests

struct CrashLogTests {

    @Test func crashLogInitialization() {
        let info: [String: Any] = [
            "name": "NSInternalInconsistencyException",
            "reason": "Test crash",
            "callStack": "Frame 1\nFrame 2"
        ]

        let crashLog = CrashLog(
            timestamp: Date(),
            info: info,
            appVersion: "1.0.0",
            osVersion: "18.0",
            deviceModel: "iPhone"
        )

        #expect(crashLog.appVersion == "1.0.0")
        #expect(crashLog.osVersion == "18.0")
        #expect(crashLog.deviceModel == "iPhone")
        #expect(crashLog.info["name"] == "NSInternalInconsistencyException")
    }

    @Test func crashLogCodable() throws {
        let info: [String: Any] = [
            "signal": "SIGABRT"
        ]

        let originalLog = CrashLog(
            timestamp: Date(),
            info: info,
            appVersion: "1.0.0",
            osVersion: "18.0",
            deviceModel: "iPhone"
        )

        let data = try JSONEncoder().encode(originalLog)
        let decoded = try JSONDecoder().decode(CrashLog.self, from: data)

        #expect(decoded.appVersion == "1.0.0")
        #expect(decoded.info["signal"] == "SIGABRT")
    }
}
