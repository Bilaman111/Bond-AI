//
//  AppDelegate.swift
//  Bond
//
//  Handles push notifications and app lifecycle events
//

import UIKit
import UserNotifications
import TikTokBusinessSDK

class AppDelegate: NSObject, UIApplicationDelegate {

    // MARK: - Application Lifecycle

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set notification delegate
        UNUserNotificationCenter.current().delegate = self

        // Register for remote notifications
        registerForRemoteNotifications()

        // Track app open event
        AnalyticsService.shared.track(.appOpen)

        // Configure TikTok Business SDK (delayed initialization)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.initializeTikTokSDK()
        }

        return true
    }

    private func initializeTikTokSDK() {
        // Initialize TikTok SDK on background thread to avoid blocking main thread
        DispatchQueue.global(qos: .utility).async {
            // Use the new API with access token
            guard let tiktokConfig = TikTokConfig(
                accessToken: "TT8yz1aViqtOOtNn7gjcLhOdT0JheMz3",
                appId: "6757111417",
                tiktokAppId: "7608633287480705040"
            ) else {
                #if DEBUG
                print("TikTok: Failed to create config")
                #endif
                return
            }

            // Initialize on main thread as required by SDK
            DispatchQueue.main.async {
                TikTokBusiness.initializeSdk(tiktokConfig)
                #if DEBUG
                print("TikTok SDK initialized successfully")
                #endif
            }
        }
    }

    // MARK: - Remote Notification Registration

    private func registerForRemoteNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { granted, error in
            if let error = error {
                AppLogger.error("Push notification authorization failed", category: AppLogger.notifications)
                return
            }

            if granted {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        // Convert token to string
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()

        // Store token for push notifications (token is not logged for security)
        Task {
            await NotificationService.shared.storeDeviceToken(tokenString)
        }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        AppLogger.error("Failed to register for remote notifications", category: AppLogger.notifications)
    }

    // MARK: - Handle Remote Notifications

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        // Handle background notification
        handleNotification(userInfo: userInfo)
        completionHandler(.newData)
    }

    private func handleNotification(userInfo: [AnyHashable: Any]) {
        // Extract notification data and handle navigation
        if let personId = userInfo["personId"] as? String {
            Task { @MainActor in
                NavigationManager.shared.navigateToPerson(id: personId)
            }
        }
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension AppDelegate: UNUserNotificationCenterDelegate {

    // Handle notification when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show banner even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }

    // Handle notification tap
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        // Handle deep linking based on notification type
        if let personId = userInfo["personId"] as? String, !personId.isEmpty {
            Task { @MainActor in
                NavigationManager.shared.navigateToPerson(id: personId)
            }
        }

        completionHandler()
    }
}

