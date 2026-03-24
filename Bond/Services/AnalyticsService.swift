//
//  AnalyticsService.swift
//  Bond
//
//  Privacy-focused analytics service for tracking user journey and feature usage
//  Uses anonymous device ID (no PII)
//

import Foundation
import UIKit

// MARK: - Event Names

enum AnalyticsEvent: String {
    // App Lifecycle
    case appInstall = "app_install"
    case appOpen = "app_open"
    case appSessionStart = "app_session_start"
    case appSessionEnd = "app_session_end"

    // Onboarding Funnel
    case onboardingStarted = "onboarding_started"
    case onboardingStepViewed = "onboarding_step_viewed"
    case onboardingProfileCreated = "onboarding_profile_created"
    case onboardingFirstPersonCreated = "onboarding_first_person_created"
    case onboardingFirstMemoryCreated = "onboarding_first_memory_created"
    case onboardingFirstDateCreated = "onboarding_first_date_created"
    case onboardingCompleted = "onboarding_completed"

    // Paywall & Purchases
    case paywallViewed = "paywall_viewed"
    case paywallPlanSelected = "paywall_plan_selected"
    case purchaseStarted = "purchase_started"
    case purchaseCompleted = "purchase_completed"
    case purchaseCancelled = "purchase_cancelled"
    case purchaseFailed = "purchase_failed"
    case restoreStarted = "restore_started"
    case restoreCompleted = "restore_completed"

    // Feature Usage
    case personCreated = "person_created"
    case personViewed = "person_viewed"
    case memoryCreated = "memory_created"
    case importantDateCreated = "important_date_created"
    case reminderCreated = "reminder_created"
    case suggestionRequested = "suggestion_requested"
    case suggestionSaved = "suggestion_saved"
    case suggestionCopied = "suggestion_copied"
    case aiChatOpened = "ai_chat_opened"
    case aiChatMessageSent = "ai_chat_message_sent"

    // Navigation
    case tabViewed = "tab_viewed"
    case screenViewed = "screen_viewed"
}

// MARK: - Event Categories

enum AnalyticsCategory: String {
    case lifecycle
    case onboarding
    case monetization
    case features
    case suggestions
    case navigation
}

// MARK: - Analytics Service

class AnalyticsService: ObservableObject {
    static let shared = AnalyticsService()

    // MARK: - Private Properties

    private let baseURL = "\(APIConfig.supabaseBaseURL)/analytics"
    private let deviceIdKey = "bond_analytics_device_id"
    private let installTrackedKey = "bond_install_tracked"
    private var eventQueue: [AnalyticsEventPayload] = []
    private var sessionId: UUID = UUID()
    private var flushTimer: Timer?
    private let flushInterval: TimeInterval = 30 // Batch events every 30 seconds
    private let maxQueueSize = 50 // Flush if queue exceeds this size
    private let queue = DispatchQueue(label: "com.bond.analytics", qos: .utility)

    // MARK: - Public Properties

    /// Anonymous device identifier (persistent)
    var deviceId: String {
        if let existing = UserDefaults.standard.string(forKey: deviceIdKey) {
            return existing
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: deviceIdKey)
        return newId
    }

    // MARK: - Initialization

    private init() {
        startFlushTimer()
        trackInstallIfNeeded()
    }

    deinit {
        flushTimer?.invalidate()
    }

    // MARK: - Session Management

    /// Start a new session (call on app open)
    func startSession() {
        sessionId = UUID()
        track(.appSessionStart)
    }

    /// End current session (call on app background)
    func endSession() {
        track(.appSessionEnd)
        flush() // Ensure session end is sent
    }

    // MARK: - Public Tracking Methods

    /// Track an event with optional properties
    func track(_ event: AnalyticsEvent, properties: [String: Any]? = nil) {
        let payload = AnalyticsEventPayload(
            deviceId: deviceId,
            eventName: event.rawValue,
            eventCategory: categorize(event).rawValue,
            eventProperties: properties ?? [:],
            appVersion: appVersion,
            osVersion: osVersion,
            deviceModel: deviceModel,
            timestamp: ISO8601DateFormatter().string(from: Date()),
            sessionId: sessionId.uuidString
        )

        enqueue(payload)

        #if DEBUG
        print("Analytics: \(event.rawValue) - \(properties ?? [:])")
        #endif
    }

    /// Track onboarding step progression
    func trackOnboardingStep(_ step: String) {
        track(.onboardingStepViewed, properties: ["step": step])
    }

    /// Track paywall view with source
    func trackPaywallViewed(source: String) {
        track(.paywallViewed, properties: ["source": source])
    }

    /// Track plan selection on paywall
    func trackPlanSelected(plan: String, price: String) {
        track(.paywallPlanSelected, properties: [
            "plan": plan,
            "price": price
        ])
    }

    /// Track purchase with outcome
    func trackPurchase(outcome: String, plan: String, price: String? = nil, error: String? = nil) {
        var properties: [String: Any] = [
            "plan": plan,
            "outcome": outcome
        ]
        if let price = price { properties["price"] = price }
        if let error = error { properties["error"] = error }

        switch outcome {
        case "started":
            track(.purchaseStarted, properties: properties)
        case "completed":
            track(.purchaseCompleted, properties: properties)
        case "cancelled":
            track(.purchaseCancelled, properties: properties)
        case "failed":
            track(.purchaseFailed, properties: properties)
        default:
            break
        }
    }

    /// Track suggestion usage
    func trackSuggestion(action: String, category: String) {
        let properties: [String: Any] = ["category": category]

        switch action {
        case "requested":
            track(.suggestionRequested, properties: properties)
        case "saved":
            track(.suggestionSaved, properties: properties)
        case "copied":
            track(.suggestionCopied, properties: properties)
        default:
            break
        }
    }

    /// Track feature creation
    func trackFeatureCreation(_ feature: String, isFirst: Bool = false) {
        let properties: [String: Any] = ["is_first": isFirst]

        switch feature {
        case "person":
            track(isFirst ? .onboardingFirstPersonCreated : .personCreated, properties: properties)
        case "memory":
            track(isFirst ? .onboardingFirstMemoryCreated : .memoryCreated, properties: properties)
        case "important_date":
            track(isFirst ? .onboardingFirstDateCreated : .importantDateCreated, properties: properties)
        case "reminder":
            track(.reminderCreated, properties: properties)
        default:
            break
        }
    }

    /// Track screen/tab views
    func trackScreenView(_ screen: String, tab: String? = nil) {
        var properties: [String: Any] = ["screen": screen]
        if let tab = tab {
            properties["tab"] = tab
            track(.tabViewed, properties: properties)
        } else {
            track(.screenViewed, properties: properties)
        }
    }

    // MARK: - Private Methods

    private func trackInstallIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: installTrackedKey) else { return }
        track(.appInstall)
        UserDefaults.standard.set(true, forKey: installTrackedKey)
    }

    private func enqueue(_ payload: AnalyticsEventPayload) {
        queue.async { [weak self] in
            self?.eventQueue.append(payload)

            // Flush if queue is getting large
            if self?.eventQueue.count ?? 0 >= self?.maxQueueSize ?? 50 {
                self?.flush()
            }
        }
    }

    private func startFlushTimer() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.flushTimer = Timer.scheduledTimer(withTimeInterval: self.flushInterval, repeats: true) { [weak self] _ in
                self?.flush()
            }
        }
    }

    /// Send queued events to server
    func flush() {
        queue.async { [weak self] in
            guard let self = self, !self.eventQueue.isEmpty else { return }

            let eventsToSend = self.eventQueue
            self.eventQueue = []

            Task {
                await self.sendEvents(eventsToSend)
            }
        }
    }

    private func sendEvents(_ events: [AnalyticsEventPayload]) async {
        guard let url = URL(string: baseURL) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &request)
        request.timeoutInterval = 15

        let body = BatchAnalyticsRequest(events: events)

        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (_, response) = try await URLSession.shared.data(for: request)

            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                // Re-queue events on failure
                await requeue(events)
            }
        } catch {
            // Re-queue events on failure (with limit to prevent infinite growth)
            await requeue(events)
            #if DEBUG
            print("Analytics: Failed to send events - \(error)")
            #endif
        }
    }

    private func requeue(_ events: [AnalyticsEventPayload]) async {
        queue.async { [weak self] in
            guard let self = self else { return }
            if self.eventQueue.count < self.maxQueueSize * 2 {
                self.eventQueue.append(contentsOf: events)
            }
        }
    }

    private func categorize(_ event: AnalyticsEvent) -> AnalyticsCategory {
        switch event {
        case .appInstall, .appOpen, .appSessionStart, .appSessionEnd:
            return .lifecycle
        case .onboardingStarted, .onboardingStepViewed, .onboardingProfileCreated,
             .onboardingFirstPersonCreated, .onboardingFirstMemoryCreated,
             .onboardingFirstDateCreated, .onboardingCompleted:
            return .onboarding
        case .paywallViewed, .paywallPlanSelected, .purchaseStarted, .purchaseCompleted,
             .purchaseCancelled, .purchaseFailed, .restoreStarted, .restoreCompleted:
            return .monetization
        case .suggestionRequested, .suggestionSaved, .suggestionCopied,
             .aiChatOpened, .aiChatMessageSent:
            return .suggestions
        case .personCreated, .personViewed, .memoryCreated, .importantDateCreated, .reminderCreated:
            return .features
        case .tabViewed, .screenViewed:
            return .navigation
        }
    }

    // MARK: - Device Info

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private var osVersion: String {
        UIDevice.current.systemVersion
    }

    private var deviceModel: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        return machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
    }
}

// MARK: - Request DTOs

private struct AnalyticsEventPayload: Codable {
    let deviceId: String
    let eventName: String
    let eventCategory: String
    let eventProperties: [String: AnyCodable]
    let appVersion: String
    let osVersion: String
    let deviceModel: String
    let timestamp: String
    let sessionId: String

    init(deviceId: String, eventName: String, eventCategory: String, eventProperties: [String: Any],
         appVersion: String, osVersion: String, deviceModel: String, timestamp: String, sessionId: String) {
        self.deviceId = deviceId
        self.eventName = eventName
        self.eventCategory = eventCategory
        self.eventProperties = eventProperties.mapValues { AnyCodable($0) }
        self.appVersion = appVersion
        self.osVersion = osVersion
        self.deviceModel = deviceModel
        self.timestamp = timestamp
        self.sessionId = sessionId
    }
}

private struct BatchAnalyticsRequest: Codable {
    let events: [AnalyticsEventPayload]
}

// MARK: - AnyCodable Helper (for flexible properties)

private struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let intValue = try? container.decode(Int.self) {
            value = intValue
        } else if let doubleValue = try? container.decode(Double.self) {
            value = doubleValue
        } else if let boolValue = try? container.decode(Bool.self) {
            value = boolValue
        } else if let stringValue = try? container.decode(String.self) {
            value = stringValue
        } else {
            value = ""
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let intValue = value as? Int {
            try container.encode(intValue)
        } else if let doubleValue = value as? Double {
            try container.encode(doubleValue)
        } else if let boolValue = value as? Bool {
            try container.encode(boolValue)
        } else if let stringValue = value as? String {
            try container.encode(stringValue)
        } else {
            try container.encode(String(describing: value))
        }
    }
}
