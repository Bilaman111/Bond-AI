//
//  DailyNotificationManager.swift
//  Bond
//
//  Manages daily push notifications with smart scheduling and rotation
//  to increase retention without feeling spammy.
//
//  ARCHITECTURE NOTES:
//  - Copy Pool: Stored in `notificationMessages` array
//  - Rotation: Tracks `lastMessageIndex` to avoid consecutive repeats
//  - Throttling: Checks `lastNotificationSentAt` and `lastAppOpenedAt`
//  - Scheduling: Uses `UNUserNotificationCenter` with calendar triggers
//

import Foundation
import UserNotifications
import SwiftUI

// MARK: - Notification Timing Preference

enum NotificationTiming: String, CaseIterable, Codable {
    case morning = "morning"      // 9 AM
    case afternoon = "afternoon"  // 2 PM
    case evening = "evening"      // 7 PM (default)
    case importantDatesOnly = "importantDatesOnly"

    var displayName: String {
        switch self {
        case .morning: return "Morning (9 AM)"
        case .afternoon: return "Afternoon (2 PM)"
        case .evening: return "Evening (7 PM)"
        case .importantDatesOnly: return "Important dates only"
        }
    }

    var hour: Int {
        switch self {
        case .morning: return 9
        case .afternoon: return 14
        case .evening: return 19
        case .importantDatesOnly: return 9 // Default for date reminders
        }
    }

    var icon: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .afternoon: return "sun.max.fill"
        case .evening: return "sunset.fill"
        case .importantDatesOnly: return "calendar.badge.clock"
        }
    }
}

// MARK: - Daily Notification Manager

class DailyNotificationManager: ObservableObject {
    static let shared = DailyNotificationManager()

    // MARK: - Published Properties

    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Keys.isEnabled)
            if isEnabled {
                scheduleDailyNotification()
            } else {
                cancelDailyNotifications()
            }
        }
    }

    @Published var timing: NotificationTiming {
        didSet {
            UserDefaults.standard.set(timing.rawValue, forKey: Keys.timing)
            if isEnabled {
                scheduleDailyNotification()
            }
        }
    }

    // MARK: - Private Properties

    private let center = UNUserNotificationCenter.current()
    private let dailyNotificationIdentifier = "bond.daily.reminder"

    // MARK: - UserDefaults Keys

    private enum Keys {
        static let isEnabled = "dailyNotifications.isEnabled"
        static let timing = "dailyNotifications.timing"
        static let lastMessageIndex = "dailyNotifications.lastMessageIndex"
        static let lastNotificationSentAt = "dailyNotifications.lastSentAt"
        static let lastAppOpenedAt = "dailyNotifications.lastAppOpened"
        static let hasAskedForPermission = "dailyNotifications.hasAskedPermission"
        static let notificationsSentThisWeek = "dailyNotifications.sentThisWeek"
        static let weekStartDate = "dailyNotifications.weekStartDate"
    }

    // MARK: - Notification Copy Pool
    // Gentle, human reminders - no shame, no streaks, no guilt

    private let notificationMessages: [(title: String, body: String)] = [
        // Universal / safest
        ("Bond", "Anything worth remembering today?"),
        ("Bond", "Quick check-in — want to save something important?"),
        ("Bond", "A small detail today can matter later."),
        ("Bond", "Save a detail now — thank yourself later."),

        // Thoughtful nudges
        ("Bond", "One thoughtful thing can go a long way."),
        ("Bond", "A small moment today could mean a lot later."),
        ("Bond", "Being present is easier when you remember."),
        ("Bond", "The little things add up."),
        ("Bond", "What made someone smile today?"),

        // Practical
        ("Bond", "Got anything you don't want to forget?"),
        ("Bond", "Future you will appreciate this."),
        ("Bond", "Noticed something worth keeping?"),

        // Relationship-focused
        ("Bond", "Who's been on your mind lately?"),
        ("Bond", "Good conversations are worth remembering."),
        ("Bond", "Small gestures, big impact."),
        ("Bond", "Remembering shows you care."),

        // Gentle prompts
        ("Bond", "Take a moment to reflect."),
        ("Bond", "Any updates for your circle?"),
        ("Bond", "Keep the connection strong."),
        ("Bond", "What's something you learned about someone?"),

        // Warm & human
        ("Bond", "Relationships grow with attention."),
        ("Bond", "The best gifts are thoughtful ones."),
        ("Bond", "A note today, a smile tomorrow."),
        ("Bond", "Stay curious about the people you love."),

        // Action-oriented
        ("Bond", "Jot down something before you forget."),
        ("Bond", "Capture a thought while it's fresh."),
        ("Bond", "Quick moment to check in?")
    ]

    // MARK: - Initialization

    private init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: Keys.isEnabled)

        if let timingRaw = UserDefaults.standard.string(forKey: Keys.timing),
           let savedTiming = NotificationTiming(rawValue: timingRaw) {
            self.timing = savedTiming
        } else {
            self.timing = .evening // Default to 7 PM
        }
    }

    // MARK: - Permission Flow

    /// Check if we should ask for notification permission
    /// Only ask after user has created a person AND saved a memory or date
    var shouldAskForPermission: Bool {
        !UserDefaults.standard.bool(forKey: Keys.hasAskedForPermission)
    }

    func markPermissionAsked() {
        UserDefaults.standard.set(true, forKey: Keys.hasAskedForPermission)
    }

    /// Request permission and enable daily notifications if granted
    func requestPermissionAndEnable() async -> Bool {
        markPermissionAsked()

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            if granted {
                isEnabled = true
                scheduleDailyNotification()
                AppLogger.info("Daily notifications enabled", category: AppLogger.notifications)
            }
            return granted
        } catch {
            AppLogger.error("Failed to request notification permission", category: AppLogger.notifications)
            return false
        }
    }

    // MARK: - Activity Tracking

    /// Call this when the app is opened to track activity
    func recordAppOpened() {
        UserDefaults.standard.set(Date(), forKey: Keys.lastAppOpenedAt)
    }

    /// Get when the app was last opened
    private var lastAppOpenedAt: Date? {
        UserDefaults.standard.object(forKey: Keys.lastAppOpenedAt) as? Date
    }

    /// Get when the last notification was sent
    private var lastNotificationSentAt: Date? {
        UserDefaults.standard.object(forKey: Keys.lastNotificationSentAt) as? Date
    }

    /// Record that a notification was sent
    private func recordNotificationSent() {
        UserDefaults.standard.set(Date(), forKey: Keys.lastNotificationSentAt)
        incrementWeeklyCount()
    }

    // MARK: - Weekly Throttling (3-4 per week target)

    private func getNotificationsSentThisWeek() -> Int {
        // Check if we need to reset the week counter
        let calendar = Calendar.current
        let now = Date()

        if let weekStart = UserDefaults.standard.object(forKey: Keys.weekStartDate) as? Date {
            // If more than 7 days have passed, reset
            if let daysDiff = calendar.dateComponents([.day], from: weekStart, to: now).day, daysDiff >= 7 {
                resetWeeklyCount()
                return 0
            }
        } else {
            // No week start recorded, start fresh
            resetWeeklyCount()
            return 0
        }

        return UserDefaults.standard.integer(forKey: Keys.notificationsSentThisWeek)
    }

    private func incrementWeeklyCount() {
        let current = getNotificationsSentThisWeek()
        UserDefaults.standard.set(current + 1, forKey: Keys.notificationsSentThisWeek)
    }

    private func resetWeeklyCount() {
        UserDefaults.standard.set(Date(), forKey: Keys.weekStartDate)
        UserDefaults.standard.set(0, forKey: Keys.notificationsSentThisWeek)
    }

    // MARK: - Scheduling Logic

    /// Determine if we should send a notification today
    /// Returns true if notification should be sent
    func shouldSendNotificationToday() -> Bool {
        // Rule 1: If user opened app in last 12 hours, skip
        if let lastOpened = lastAppOpenedAt {
            let hoursSinceOpened = Date().timeIntervalSince(lastOpened) / 3600
            if hoursSinceOpened < 12 {
                AppLogger.debug("Skipping notification - app opened \(Int(hoursSinceOpened))h ago", category: AppLogger.notifications)
                return false
            }
        }

        // Rule 2: If notification sent in last 24 hours, skip
        if let lastSent = lastNotificationSentAt {
            let hoursSinceSent = Date().timeIntervalSince(lastSent) / 3600
            if hoursSinceSent < 24 {
                AppLogger.debug("Skipping notification - sent \(Int(hoursSinceSent))h ago", category: AppLogger.notifications)
                return false
            }
        }

        // Rule 3: Limit to ~4 per week
        let sentThisWeek = getNotificationsSentThisWeek()
        if sentThisWeek >= 4 {
            AppLogger.debug("Skipping notification - already sent \(sentThisWeek) this week", category: AppLogger.notifications)
            return false
        }

        return true
    }

    // MARK: - Message Rotation

    /// Get the next message, avoiding consecutive repeats
    private func getNextMessage() -> (title: String, body: String) {
        let lastIndex = UserDefaults.standard.integer(forKey: Keys.lastMessageIndex)
        var newIndex: Int

        // Pick a random index that's different from the last one
        repeat {
            newIndex = Int.random(in: 0..<notificationMessages.count)
        } while newIndex == lastIndex && notificationMessages.count > 1

        UserDefaults.standard.set(newIndex, forKey: Keys.lastMessageIndex)
        return notificationMessages[newIndex]
    }

    // MARK: - Schedule Daily Notification

    /// Schedule the daily notification based on user's timing preference
    func scheduleDailyNotification() {
        guard isEnabled else { return }

        // Cancel existing daily notifications first
        cancelDailyNotifications()

        // Don't schedule if "Important dates only" mode
        if timing == .importantDatesOnly {
            AppLogger.debug("Important dates only mode - skipping daily notification", category: AppLogger.notifications)
            return
        }

        // Create the notification content
        let message = getNextMessage()
        let content = UNMutableNotificationContent()
        content.title = message.title
        content.body = message.body
        content.sound = .default
        content.categoryIdentifier = "DAILY_REMINDER"

        // Create trigger for the specified time
        var dateComponents = DateComponents()
        dateComponents.hour = timing.hour
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: true
        )

        let request = UNNotificationRequest(
            identifier: dailyNotificationIdentifier,
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error = error {
                AppLogger.error("Failed to schedule daily notification: \(error.localizedDescription)", category: AppLogger.notifications)
            } else {
                AppLogger.info("Daily notification scheduled for \(self.timing.displayName)", category: AppLogger.notifications)
            }
        }
    }

    /// Cancel all daily notifications
    func cancelDailyNotifications() {
        center.removePendingNotificationRequests(withIdentifiers: [dailyNotificationIdentifier])
        AppLogger.debug("Cancelled daily notifications", category: AppLogger.notifications)
    }

    // MARK: - Smart Notification Delivery

    /// Called by notification extension or app to decide if notification should show
    /// This implements the throttling logic at delivery time
    func handleNotificationDelivery() {
        guard shouldSendNotificationToday() else {
            // Cancel the pending notification for today
            return
        }

        // Record that notification was sent
        recordNotificationSent()

        // Schedule next one with a new message
        scheduleDailyNotification()
    }

    // MARK: - Important Date Notifications

    /// Check if there are important dates coming up (for "Important dates only" mode)
    func hasUpcomingImportantDates(within days: Int = 7, dates: [ImportantDate]) -> Bool {
        let now = Date()
        let calendar = Calendar.current

        for date in dates {
            guard let nextOccurrence = date.nextOccurrence else { continue }

            if let daysDiff = calendar.dateComponents([.day], from: now, to: nextOccurrence).day,
               daysDiff >= 0 && daysDiff <= days {
                return true
            }
        }

        return false
    }

    /// Get upcoming dates for notification content
    func getUpcomingDateNotification(dates: [ImportantDate]) -> (title: String, body: String)? {
        let now = Date()
        let calendar = Calendar.current

        // Find the nearest upcoming date
        var nearestDate: ImportantDate?
        var nearestDays = Int.max

        for date in dates {
            guard let nextOccurrence = date.nextOccurrence else { continue }

            if let daysDiff = calendar.dateComponents([.day], from: now, to: nextOccurrence).day,
               daysDiff >= 0 && daysDiff < nearestDays {
                nearestDays = daysDiff
                nearestDate = date
            }
        }

        guard let date = nearestDate else { return nil }

        let personName = date.person?.name ?? "Someone"
        let firstName = personName.components(separatedBy: " ").first ?? personName

        switch nearestDays {
        case 0:
            return ("Today", "\(firstName)'s \(date.displayTitle.lowercased()) is today!")
        case 1:
            return ("Tomorrow", "\(firstName)'s \(date.displayTitle.lowercased()) is tomorrow.")
        case 2...3:
            return ("Coming up", "\(firstName)'s \(date.displayTitle.lowercased()) is in \(nearestDays) days.")
        case 4...7:
            return ("This week", "\(firstName)'s \(date.displayTitle.lowercased()) is coming up.")
        default:
            return nil
        }
    }
}

