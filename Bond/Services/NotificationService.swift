//
//  NotificationService.swift
//  Bond
//
//  Handles local and push notification scheduling and management
//

import Foundation
import UserNotifications
import SwiftUI
import UIKit
import Security

class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published var isAuthorized = false
    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published var deviceToken: String?

    private let center = UNUserNotificationCenter.current()
    private let deviceTokenURL = "https://aciewewldntxdzpvzahs.supabase.co/functions/v1/register-device"
    private let keychainService = "com.bond.deviceToken"
    private let keychainAccount = "pushToken"

    private init() {
        Task {
            await checkAuthorizationStatus()
            // Load token from Keychain on init
            deviceToken = getDeviceTokenFromKeychain()
        }
    }

    // MARK: - Keychain Storage (Secure)

    private func saveDeviceTokenToKeychain(_ token: String) {
        // Delete existing token first
        deleteDeviceTokenFromKeychain()

        guard let tokenData = token.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: tokenData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            AppLogger.error("Failed to save device token to Keychain", category: AppLogger.notifications)
        }
    }

    private func getDeviceTokenFromKeychain() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            return nil
        }

        return token
    }

    private func deleteDeviceTokenFromKeychain() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]

        SecItemDelete(query as CFDictionary)
    }

    /// Clear stored device token (for account deletion)
    func clearDeviceToken() {
        deleteDeviceTokenFromKeychain()
        deviceToken = nil
    }

    // MARK: - Push Notifications

    /// Store device token securely in Keychain and send to backend
    func storeDeviceToken(_ token: String) async {
        deviceToken = token
        saveDeviceTokenToKeychain(token)

        // Send to backend for push notification delivery
        await sendTokenToBackend(token)
    }

    /// Send device token to Supabase for push notification targeting
    private func sendTokenToBackend(_ token: String) async {
        guard let url = URL(string: deviceTokenURL) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        APIConfig.addAuthHeaders(to: &request)
        request.timeoutInterval = 10

        let body: [String: Any] = [
            "deviceToken": token,
            "platform": "ios",
            "appVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (_, response) = try await URLSession.shared.data(for: request)

            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                AppLogger.info("Device token registered", category: AppLogger.notifications)
            }
        } catch {
            AppLogger.error("Failed to register device token", category: AppLogger.notifications)
        }
    }

    /// Request push notification permission and register
    func requestPushNotificationPermission() async -> Bool {
        let granted = await requestAuthorization()

        if granted {
            await MainActor.run {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }

        return granted
    }

    // MARK: - Authorization

    func checkAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
        isAuthorized = settings.authorizationStatus == .authorized
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            await checkAuthorizationStatus()
            return granted
        } catch {
            AppLogger.error("Notification authorization failed", category: AppLogger.notifications)
            return false
        }
    }

    // MARK: - Schedule Notifications

    func scheduleNotifications(for date: ImportantDate) async {
        guard isAuthorized else { return }

        // Cancel any existing notifications for this date
        await cancelNotifications(for: date)

        // Schedule new notifications
        let notifications = date.notificationDates()

        for notification in notifications {
            let content = UNMutableNotificationContent()
            content.title = date.notificationTitle(for: notification.offset)
            content.body = date.notificationBody(for: notification.offset)
            content.sound = .default
            content.categoryIdentifier = "IMPORTANT_DATE"

            // Add user info for handling
            content.userInfo = [
                "dateId": date.id.uuidString,
                "personId": date.person?.id.uuidString ?? "",
                "offset": notification.offset
            ]

            // Create trigger
            let triggerDate = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: notification.date
            )
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: triggerDate,
                repeats: false
            )

            let request = UNNotificationRequest(
                identifier: notification.identifier,
                content: content,
                trigger: trigger
            )

            do {
                try await center.add(request)
                AppLogger.debug("Scheduled notification", category: AppLogger.notifications)
            } catch {
                AppLogger.error("Failed to schedule notification", category: AppLogger.notifications)
            }
        }
    }

    func scheduleAllNotifications(for dates: [ImportantDate]) async {
        for date in dates {
            await scheduleNotifications(for: date)
        }
    }

    // MARK: - Cancel Notifications

    func cancelNotifications(for date: ImportantDate) async {
        let identifiers = date.notificationIdentifiers
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        AppLogger.debug("Cancelled notifications for date", category: AppLogger.notifications)
    }

    func cancelAllNotifications() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        AppLogger.debug("Cancelled all notifications", category: AppLogger.notifications)
    }

    // MARK: - Reschedule

    func rescheduleNotifications(for date: ImportantDate) async {
        await cancelNotifications(for: date)
        await scheduleNotifications(for: date)
    }

    func rescheduleAllNotifications(for dates: [ImportantDate]) async {
        cancelAllNotifications()
        await scheduleAllNotifications(for: dates)
    }

    // MARK: - Custom Reminder Notifications

    func scheduleNotification(for reminder: CustomReminder) async {
        guard isAuthorized, reminder.isActive else { return }

        // Cancel any existing notification for this reminder
        await cancelNotification(for: reminder)

        // Get the next occurrence
        guard let nextDate = reminder.nextOccurrence else { return }

        let content = UNMutableNotificationContent()
        content.title = reminder.notificationTitle
        content.body = reminder.notificationBody
        content.sound = .default
        content.categoryIdentifier = "CUSTOM_REMINDER"

        content.userInfo = [
            "reminderId": reminder.id.uuidString,
            "type": "customReminder"
        ]

        // Schedule for 9 AM on the next occurrence date
        var triggerComponents = Calendar.current.dateComponents(
            [.year, .month, .day],
            from: nextDate
        )
        triggerComponents.hour = 9
        triggerComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: triggerComponents,
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: reminder.notificationIdentifier,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            AppLogger.debug("Scheduled reminder notification for \(reminder.title)", category: AppLogger.notifications)
        } catch {
            AppLogger.error("Failed to schedule reminder notification", category: AppLogger.notifications)
        }
    }

    func scheduleAllNotifications(for reminders: [CustomReminder]) async {
        for reminder in reminders where reminder.isActive {
            await scheduleNotification(for: reminder)
        }
    }

    func cancelNotification(for reminder: CustomReminder) async {
        center.removePendingNotificationRequests(withIdentifiers: [reminder.notificationIdentifier])
        AppLogger.debug("Cancelled notification for reminder", category: AppLogger.notifications)
    }

    func rescheduleNotification(for reminder: CustomReminder) async {
        await cancelNotification(for: reminder)
        if reminder.isActive {
            await scheduleNotification(for: reminder)
        }
    }

    func rescheduleAllReminderNotifications(for reminders: [CustomReminder]) async {
        for reminder in reminders {
            await rescheduleNotification(for: reminder)
        }
    }

    // MARK: - Toggle

    func setNotificationsEnabled(_ enabled: Bool, dates: [ImportantDate]) async {
        if enabled {
            let authorized = await requestAuthorization()
            if authorized {
                await rescheduleAllNotifications(for: dates)
            }
        } else {
            cancelAllNotifications()
        }
    }

    // MARK: - Pending Notifications

    func getPendingNotifications() async -> [UNNotificationRequest] {
        await center.pendingNotificationRequests()
    }

    func logPendingNotifications() async {
        let requests = await getPendingNotifications()
        AppLogger.debug("Pending notifications count: \(requests.count)", category: AppLogger.notifications)
    }

    // MARK: - Open Settings

    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

