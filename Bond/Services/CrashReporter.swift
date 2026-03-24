//
//  CrashReporter.swift
//  Bond
//
//  Crash reporting and error tracking service
//  Ready for integration with Firebase Crashlytics or Sentry
//

import Foundation
import UIKit

// MARK: - Crash Reporter

/// Centralized crash reporting and error tracking
@MainActor
final class CrashReporter {
    static let shared = CrashReporter()

    private let errorLogURL = "https://aciewewldntxdzpvzahs.supabase.co/functions/v1/log-error"

    /// Check if crash reporting is enabled (opt-out available in Settings)
    var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: "crashReportingEnabled")
    }

    private init() {
        // Default to enabled if not set
        if UserDefaults.standard.object(forKey: "crashReportingEnabled") == nil {
            UserDefaults.standard.set(true, forKey: "crashReportingEnabled")
        }
        setupCrashHandling()
    }

    // MARK: - Setup

    /// Configure crash handling on app launch
    func configure() {
        AppLogger.app.info("CrashReporter configured")

        // Set user context
        setUserContext()

        // Log app launch
        log("App launched", level: .info)
    }

    private func setupCrashHandling() {
        // Set up uncaught exception handler
        NSSetUncaughtExceptionHandler { exception in
            CrashReporter.handleException(exception)
        }

        // Set up signal handlers for crashes
        signal(SIGABRT) { _ in CrashReporter.handleSignal("SIGABRT") }
        signal(SIGILL) { _ in CrashReporter.handleSignal("SIGILL") }
        signal(SIGSEGV) { _ in CrashReporter.handleSignal("SIGSEGV") }
        signal(SIGFPE) { _ in CrashReporter.handleSignal("SIGFPE") }
        signal(SIGBUS) { _ in CrashReporter.handleSignal("SIGBUS") }
        signal(SIGPIPE) { _ in CrashReporter.handleSignal("SIGPIPE") }
    }

    private static func handleException(_ exception: NSException) {
        let info: [String: Any] = [
            "name": exception.name.rawValue,
            "reason": exception.reason ?? "Unknown",
            "callStack": exception.callStackSymbols.joined(separator: "\n")
        ]
        saveCrashLog(info)
    }

    private static func handleSignal(_ signal: String) {
        let info: [String: Any] = [
            "signal": signal,
            "callStack": Thread.callStackSymbols.joined(separator: "\n")
        ]
        saveCrashLog(info)
    }

    private static func saveCrashLog(_ info: [String: Any]) {
        // Save crash log to disk for next launch
        let crashLog = CrashLog(
            timestamp: Date(),
            info: info,
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown",
            osVersion: UIDevice.current.systemVersion,
            deviceModel: UIDevice.current.model
        )

        if let data = try? JSONEncoder().encode(crashLog) {
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("crash_log.json")
            try? data.write(to: url)
        }
    }

    // MARK: - User Context

    private func setUserContext() {
        // Set anonymous user context for crash reports
        // In production, you might want to set a user ID here
    }

    func setUserID(_ userID: String?) {
        // Set user ID for crash reports
        // Firebase: Crashlytics.crashlytics().setUserID(userID ?? "")
        // Sentry: SentrySDK.setUser(User(userId: userID))
        AppLogger.app.debug("User ID set for crash reporting")
    }

    // MARK: - Logging

    /// Log levels for categorizing messages
    enum LogLevel: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
        case critical = "CRITICAL"
    }

    /// Log a message
    func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent
        let logMessage = "[\(level.rawValue)] \(fileName):\(line) \(function) - \(message)"

        switch level {
        case .debug:
            AppLogger.debug(message)
        case .info:
            AppLogger.info(message)
        case .warning:
            AppLogger.warning(message)
        case .error, .critical:
            AppLogger.error(message)
        }

        #if DEBUG
        print(logMessage)
        #endif
    }

    /// Record a non-fatal error
    func recordError(_ error: Error, context: [String: Any]? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let fileName = (file as NSString).lastPathComponent

        AppLogger.error(error, context: "\(fileName):\(line)")

        // In production with Firebase:
        // Crashlytics.crashlytics().record(error: error)

        // In production with Sentry:
        // SentrySDK.capture(error: error)

        // Send to backend
        Task {
            await sendErrorToBackend(error, context: context)
        }
    }

    /// Record a non-fatal error with message
    func recordError(_ message: String, context: [String: Any]? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let error = BondError.custom(message)
        recordError(error, context: context, file: file, function: function, line: line)
    }

    // MARK: - Breadcrumbs

    /// Leave a breadcrumb for debugging crashes
    func leaveBreadcrumb(_ message: String, category: String = "app") {
        // Firebase: Crashlytics.crashlytics().log(message)
        // Sentry: SentrySDK.addBreadcrumb(Breadcrumb(level: .info, category: category))

        AppLogger.debug("Breadcrumb: [\(category)] \(message)")
    }

    /// Leave a navigation breadcrumb
    func logScreenView(_ screenName: String) {
        leaveBreadcrumb("Viewed \(screenName)", category: "navigation")
    }

    /// Leave an action breadcrumb
    func logAction(_ action: String, target: String? = nil) {
        let message = target != nil ? "\(action) on \(target!)" : action
        leaveBreadcrumb(message, category: "action")
    }

    // MARK: - Check for Previous Crash

    /// Check if app crashed in previous session
    func checkForPreviousCrash() -> CrashLog? {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("crash_log.json")

        guard let data = try? Data(contentsOf: url),
              let crashLog = try? JSONDecoder().decode(CrashLog.self, from: data) else {
            return nil
        }

        // Delete the crash log after reading
        try? FileManager.default.removeItem(at: url)

        // Send to backend
        Task {
            await sendCrashLogToBackend(crashLog)
        }

        return crashLog
    }

    // MARK: - Backend Reporting

    private func sendErrorToBackend(_ error: Error, context: [String: Any]?) async {
        guard isEnabled else { return }
        guard let url = URL(string: errorLogURL) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &request)
        request.timeoutInterval = 10

        let body: [String: Any] = [
            "type": "error",
            "message": error.localizedDescription,
            "context": context ?? [:],
            "appVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown",
            "osVersion": UIDevice.current.systemVersion,
            "timestamp": ISO8601DateFormatter().string(from: Date())
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let _ = try await URLSession.shared.data(for: request)
        } catch {
            AppLogger.error("Failed to send error to backend: \(error.localizedDescription)")
        }
    }

    private func sendCrashLogToBackend(_ crashLog: CrashLog) async {
        guard isEnabled else { return }
        guard let url = URL(string: errorLogURL) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &request)
        request.timeoutInterval = 10

        let body: [String: Any] = [
            "type": "crash",
            "info": crashLog.info,
            "appVersion": crashLog.appVersion,
            "osVersion": crashLog.osVersion,
            "deviceModel": crashLog.deviceModel,
            "timestamp": ISO8601DateFormatter().string(from: crashLog.timestamp)
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let _ = try await URLSession.shared.data(for: request)
            AppLogger.info("Previous crash log sent to backend")
        } catch {
            AppLogger.error("Failed to send crash log to backend: \(error.localizedDescription)")
        }
    }
}

// MARK: - Crash Log Model

struct CrashLog: Codable {
    let timestamp: Date
    let info: [String: String]
    let appVersion: String
    let osVersion: String
    let deviceModel: String

    init(timestamp: Date, info: [String: Any], appVersion: String, osVersion: String, deviceModel: String) {
        self.timestamp = timestamp
        self.info = info.mapValues { "\($0)" }
        self.appVersion = appVersion
        self.osVersion = osVersion
        self.deviceModel = deviceModel
    }
}

// MARK: - Bond Error

/// Custom error type for Bond app
enum BondError: LocalizedError {
    case network(String)
    case data(String)
    case auth(String)
    case subscription(String)
    case sync(String)
    case custom(String)

    var errorDescription: String? {
        switch self {
        case .network(let message): return "Network Error: \(message)"
        case .data(let message): return "Data Error: \(message)"
        case .auth(let message): return "Auth Error: \(message)"
        case .subscription(let message): return "Subscription Error: \(message)"
        case .sync(let message): return "Sync Error: \(message)"
        case .custom(let message): return message
        }
    }
}
