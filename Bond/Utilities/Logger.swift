//
//  Logger.swift
//  Bond
//
//  Structured logging system using Apple's unified logging
//

import Foundation
import os.log

// MARK: - App Logger

/// Centralized logging for Bond app with categorized subsystems
enum AppLogger {
    /// Subsystem identifier for all Bond logs
    private static let subsystem = Bundle.main.bundleIdentifier ?? "io.Bond.Bond"

    // MARK: - Category Loggers

    /// Network and API related logs
    static let network = Logger(subsystem: subsystem, category: "Network")

    /// Data persistence and SwiftData logs
    static let data = Logger(subsystem: subsystem, category: "Data")

    /// UI and view-related logs
    static let ui = Logger(subsystem: subsystem, category: "UI")

    /// Authentication and subscription logs
    static let auth = Logger(subsystem: subsystem, category: "Auth")

    /// Notification scheduling and delivery logs
    static let notifications = Logger(subsystem: subsystem, category: "Notifications")

    /// AI suggestions and chat logs
    static let ai = Logger(subsystem: subsystem, category: "AI")

    /// iCloud sync logs
    static let sync = Logger(subsystem: subsystem, category: "Sync")

    /// General app lifecycle logs
    static let app = Logger(subsystem: subsystem, category: "App")

    // MARK: - Convenience Methods

    /// Log a debug message
    static func debug(_ message: String, category: Logger = app) {
        category.debug("\(message, privacy: .public)")
    }

    /// Log an info message
    static func info(_ message: String, category: Logger = app) {
        category.info("\(message, privacy: .public)")
    }

    /// Log a warning message
    static func warning(_ message: String, category: Logger = app) {
        category.warning("⚠️ \(message, privacy: .public)")
    }

    /// Log an error message
    static func error(_ message: String, category: Logger = app) {
        category.error("❌ \(message, privacy: .public)")
    }

    /// Log a critical/fault message
    static func critical(_ message: String, category: Logger = app) {
        category.critical("🔥 \(message, privacy: .public)")
    }

    /// Log an error with the Error object
    static func error(_ error: Error, context: String? = nil, category: Logger = app) {
        let contextString = context.map { "[\($0)] " } ?? ""
        category.error("❌ \(contextString, privacy: .public)\(error.localizedDescription, privacy: .public)")
    }
}

// MARK: - Log Extensions

extension Logger {
    /// Log network request
    func request(_ method: String, url: String) {
        self.info("📤 \(method, privacy: .public) \(url, privacy: .public)")
    }

    /// Log network response
    func response(_ statusCode: Int, url: String) {
        if (200...299).contains(statusCode) {
            self.info("📥 \(statusCode, privacy: .public) \(url, privacy: .public)")
        } else {
            self.warning("📥 \(statusCode, privacy: .public) \(url, privacy: .public)")
        }
    }

    /// Log with timing
    func timed(_ message: String, duration: TimeInterval) {
        self.info("\(message, privacy: .public) [\(String(format: "%.2f", duration * 1000), privacy: .public)ms]")
    }
}

// MARK: - Debug Only Logging

#if DEBUG
/// Print to console only in debug builds
func debugLog(_ items: Any..., separator: String = " ", terminator: String = "\n") {
    let output = items.map { "\($0)" }.joined(separator: separator)
    print(output, terminator: terminator)
}
#else
func debugLog(_ items: Any..., separator: String = " ", terminator: String = "\n") {
    // No-op in release builds
}
#endif
