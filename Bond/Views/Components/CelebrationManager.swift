//
//  CelebrationManager.swift
//  Bond
//
//  Manages celebration feedback (toasts + haptics) for milestone moments
//

import SwiftUI

class CelebrationManager: ObservableObject {
    static let shared = CelebrationManager()

    // MARK: - AppStorage Flags for First-Time Celebrations
    @AppStorage("hasAddedFirstPerson") private var hasAddedFirstPerson = false
    @AppStorage("hasAddedFirstMemory") private var hasAddedFirstMemory = false
    @AppStorage("hasAddedFirstImportantDate") private var hasAddedFirstImportantDate = false

    // MARK: - Published State
    @Published var currentToast: ToastConfig? = nil

    // MARK: - Queue for Multiple Toasts
    private var toastQueue: [ToastConfig] = []
    private var isShowingToast = false

    // MARK: - Public Methods

    /// Show a custom toast
    func showToast(_ config: ToastConfig) {
        toastQueue.append(config)
        processQueue()
    }

    /// Celebrate a message with icon and haptic
    func celebrate(message: String, icon: String, haptic: HapticType = .success) {
        let config = ToastConfig(message: message, icon: icon, hapticType: haptic)
        showToast(config)
    }

    /// Dismiss current toast
    func dismissToast() {
        currentToast = nil
        isShowingToast = false

        // Process next toast after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.processQueue()
        }
    }

    // MARK: - Milestone Celebrations

    /// Called when a person is added
    func personAdded() {
        let isFirst = !hasAddedFirstPerson
        if isFirst {
            hasAddedFirstPerson = true
            showToast(.firstPersonAdded)
        }
        AnalyticsService.shared.trackFeatureCreation("person", isFirst: isFirst)
    }

    /// Called when a memory is added
    func memoryAdded() {
        let isFirst = !hasAddedFirstMemory
        if isFirst {
            hasAddedFirstMemory = true
            showToast(.firstMemoryAdded)
        } else {
            // Show subtle feedback for subsequent memories
            showToast(.memoryAdded)
        }
        AnalyticsService.shared.trackFeatureCreation("memory", isFirst: isFirst)
    }

    /// Called when an important date is added
    func importantDateAdded() {
        let isFirst = !hasAddedFirstImportantDate
        if isFirst {
            hasAddedFirstImportantDate = true
            showToast(.importantDateAdded)
        }
        AnalyticsService.shared.trackFeatureCreation("important_date", isFirst: isFirst)
    }

    /// Called when a reminder is created
    func reminderCreated() {
        showToast(.reminderCreated)
        AnalyticsService.shared.trackFeatureCreation("reminder")
    }

    // MARK: - Reset (for testing)
    func resetAllFlags() {
        hasAddedFirstPerson = false
        hasAddedFirstMemory = false
        hasAddedFirstImportantDate = false
    }

    // MARK: - Private Methods

    private func processQueue() {
        guard !isShowingToast, !toastQueue.isEmpty else { return }

        isShowingToast = true
        let nextToast = toastQueue.removeFirst()

        withAnimation(.smoothSpring) {
            currentToast = nextToast
        }
    }
}

