//
//  ErrorHandling.swift
//  Bond
//
//  Error handling utilities and global error state management
//

import Foundation
import SwiftUI

// MARK: - Error Handler

/// Global error handler for presenting errors to users
@MainActor
final class ErrorHandler: ObservableObject {
    static let shared = ErrorHandler()

    @Published var currentError: AppError?
    @Published var showingError = false

    private init() {}

    /// Handle an error with optional user-facing alert
    func handle(_ error: Error, showAlert: Bool = true, context: String? = nil) {
        let appError = AppError(from: error, context: context)

        // Log the error
        CrashReporter.shared.recordError(error, context: context != nil ? ["context": context!] : nil)

        if showAlert {
            currentError = appError
            showingError = true
            haptic(.error)
        }
    }

    /// Handle an error silently (log only, no UI)
    func handleSilently(_ error: Error, context: String? = nil) {
        handle(error, showAlert: false, context: context)
    }

    /// Show a custom error message
    func showError(_ message: String, title: String = "Error") {
        currentError = AppError(title: title, message: message, isRetryable: false)
        showingError = true
        haptic(.error)
    }

    /// Dismiss current error
    func dismissError() {
        showingError = false
        currentError = nil
    }
}

// MARK: - App Error

/// User-friendly error representation
struct AppError: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let isRetryable: Bool
    let retryAction: (() -> Void)?

    init(title: String = "Error", message: String, isRetryable: Bool = false, retryAction: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.isRetryable = isRetryable
        self.retryAction = retryAction
    }

    init(from error: Error, context: String? = nil) {
        self.retryAction = nil

        switch error {
        case let suggestionError as SuggestionServiceError:
            self.title = "Suggestion Error"
            self.message = suggestionError.localizedDescription
            self.isRetryable = suggestionError == .serverError

        case let feedbackError as FeedbackError:
            self.title = "Feedback Error"
            self.message = feedbackError.localizedDescription
            self.isRetryable = feedbackError == .serverError

        case let bondError as BondError:
            self.title = "Error"
            self.message = bondError.localizedDescription ?? "An unexpected error occurred"
            self.isRetryable = false

        case let urlError as URLError:
            self.title = "Connection Error"
            switch urlError.code {
            case .notConnectedToInternet:
                self.message = "No internet connection. Please check your network and try again."
            case .timedOut:
                self.message = "The request timed out. Please try again."
            case .cannotFindHost, .cannotConnectToHost:
                self.message = "Unable to connect to the server. Please try again later."
            default:
                self.message = "A network error occurred. Please try again."
            }
            self.isRetryable = true

        default:
            self.title = context ?? "Error"
            self.message = error.localizedDescription
            self.isRetryable = false
        }
    }
}

// MARK: - Error Alert Modifier

/// View modifier for displaying error alerts
struct ErrorAlertModifier: ViewModifier {
    @ObservedObject var errorHandler = ErrorHandler.shared

    func body(content: Content) -> some View {
        content
            .alert(
                errorHandler.currentError?.title ?? "Error",
                isPresented: $errorHandler.showingError,
                presenting: errorHandler.currentError
            ) { error in
                if error.isRetryable, let retry = error.retryAction {
                    Button("Retry") {
                        retry()
                    }
                }
                Button("OK", role: .cancel) {
                    errorHandler.dismissError()
                }
            } message: { error in
                Text(error.message)
            }
    }
}

extension View {
    /// Add global error alert handling to a view
    func withErrorHandling() -> some View {
        modifier(ErrorAlertModifier())
    }
}

// MARK: - Result Extension

extension Result {
    /// Handle result with error handler
    @MainActor
    func handleError(context: String? = nil) {
        if case .failure(let error) = self {
            ErrorHandler.shared.handle(error, context: context)
        }
    }
}

// MARK: - Task Extension

extension Task where Failure == Error {
    /// Execute a throwing task with automatic error handling
    @discardableResult
    static func catching(
        priority: TaskPriority? = nil,
        showAlert: Bool = true,
        context: String? = nil,
        operation: @escaping @Sendable () async throws -> Success
    ) -> Task<Success?, Never> {
        Task<Success?, Never>(priority: priority) {
            do {
                return try await operation()
            } catch {
                await MainActor.run {
                    if showAlert {
                        ErrorHandler.shared.handle(error, context: context)
                    } else {
                        ErrorHandler.shared.handleSilently(error, context: context)
                    }
                }
                return nil
            }
        }
    }
}

// MARK: - Try-Catch Helper

/// Execute a throwing closure with automatic error handling
@MainActor
func tryWithErrorHandling<T>(
    context: String? = nil,
    showAlert: Bool = true,
    _ operation: () throws -> T
) -> T? {
    do {
        return try operation()
    } catch {
        if showAlert {
            ErrorHandler.shared.handle(error, context: context)
        } else {
            ErrorHandler.shared.handleSilently(error, context: context)
        }
        return nil
    }
}

/// Execute an async throwing closure with automatic error handling
@MainActor
func tryAsyncWithErrorHandling<T>(
    context: String? = nil,
    showAlert: Bool = true,
    _ operation: () async throws -> T
) async -> T? {
    do {
        return try await operation()
    } catch {
        if showAlert {
            ErrorHandler.shared.handle(error, context: context)
        } else {
            ErrorHandler.shared.handleSilently(error, context: context)
        }
        return nil
    }
}
