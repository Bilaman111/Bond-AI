//
//  FeedbackService.swift
//  Bond
//
//  Handles sending user feedback to Supabase Edge Function
//

import Foundation
import UIKit
import SwiftUI

class FeedbackService: ObservableObject {
    static let shared = FeedbackService()

    @Published var isLoading = false
    @Published var error: FeedbackError?

    private let baseURL = "https://aciewewldntxdzpvzahs.supabase.co/functions/v1/feedback"

    private init() {}

    // MARK: - Send Feedback

    func sendFeedback(
        topic: String,
        message: String,
        email: String?
    ) async throws -> FeedbackResponse {
        isLoading = true
        error = nil

        defer { isLoading = false }

        // Build request
        let request = FeedbackRequest(
            topic: topic,
            message: message,
            email: email?.isEmpty == true ? nil : email,
            appVersion: appVersion,
            deviceInfo: deviceInfo
        )

        do {
            let response = try await performRequest(request)
            return response
        } catch let feedbackError as FeedbackError {
            self.error = feedbackError
            throw feedbackError
        } catch {
            let feedbackError = FeedbackError.serverError
            self.error = feedbackError
            throw feedbackError
        }
    }

    // MARK: - API Request

    private func performRequest(_ request: FeedbackRequest) async throws -> FeedbackResponse {
        guard let url = URL(string: baseURL) else {
            throw FeedbackError.serverError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &urlRequest)
        urlRequest.timeoutInterval = 15

        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            throw FeedbackError.serverError
        }

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw FeedbackError.serverError
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let response = try JSONDecoder().decode(FeedbackResponse.self, from: data)
                return response
            } catch {
                throw FeedbackError.serverError
            }
        case 400:
            throw FeedbackError.invalidInput
        case 429:
            throw FeedbackError.rateLimit
        case 500, 502, 503:
            throw FeedbackError.serverError
        default:
            throw FeedbackError.serverError
        }
    }

    // MARK: - Device Info

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private var deviceInfo: String {
        let device = UIDevice.current
        return "\(device.model), iOS \(device.systemVersion)"
    }
}

// MARK: - Request/Response DTOs

struct FeedbackRequest: Codable {
    let topic: String
    let message: String
    let email: String?
    let appVersion: String?
    let deviceInfo: String?
}

struct FeedbackResponse: Codable {
    let success: Bool
    let message: String
    let id: String?
}

// MARK: - Errors

enum FeedbackError: Error {
    case offline
    case invalidInput
    case rateLimit
    case serverError

    var localizedDescription: String {
        switch self {
        case .offline: return "You're offline. Please check your connection."
        case .invalidInput: return "Please check your message and try again."
        case .rateLimit: return "Too many requests. Please try again later."
        case .serverError: return "Something went wrong. Please try again."
        }
    }
}

