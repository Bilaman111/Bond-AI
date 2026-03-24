//
//  NavigationManager.swift
//  Bond
//
//  Manages app navigation and deep linking
//

import Foundation
import SwiftUI

class NavigationManager: ObservableObject {
    static let shared = NavigationManager()

    // MARK: - Navigation State

    /// The person ID to navigate to (set from push notification)
    @Published var pendingPersonId: String?

    /// Whether to show a specific person's detail view
    @Published var shouldShowPersonDetail = false

    /// The selected tab in the main tab view
    @Published var selectedTab: AppTab = .home

    private init() {}

    // MARK: - Navigation Actions

    /// Navigate to a specific person's profile
    func navigateToPerson(id: String) {
        pendingPersonId = id
        selectedTab = .people
        shouldShowPersonDetail = true

        // Haptic feedback
        haptic(.light)
    }

    /// Navigate to home tab
    func navigateToHome() {
        selectedTab = .home
        clearPendingNavigation()
    }

    /// Navigate to suggestions tab
    func navigateToSuggestions() {
        selectedTab = .suggestions
        clearPendingNavigation()
    }

    /// Navigate to people tab
    func navigateToPeople() {
        selectedTab = .people
        clearPendingNavigation()
    }

    /// Navigate to settings tab
    func navigateToSettings() {
        selectedTab = .settings
        clearPendingNavigation()
    }

    /// Clear any pending navigation
    func clearPendingNavigation() {
        pendingPersonId = nil
        shouldShowPersonDetail = false
    }

    // MARK: - Handle Deep Links

    /// Handle a URL deep link
    func handleDeepLink(_ url: URL) -> Bool {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
              components.scheme == "bond" else {
            return false
        }

        switch components.host {
        case "person":
            if let personId = components.queryItems?.first(where: { $0.name == "id" })?.value {
                navigateToPerson(id: personId)
                return true
            }

        case "home":
            navigateToHome()
            return true

        case "suggestions":
            navigateToSuggestions()
            return true

        case "people":
            navigateToPeople()
            return true

        case "settings":
            navigateToSettings()
            return true

        default:
            break
        }

        return false
    }
}

// MARK: - App Tabs

enum AppTab: String, CaseIterable {
    case home = "Home"
    case suggestions = "Suggestions"
    case people = "People"
    case settings = "Settings"

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .suggestions: return "sparkles"
        case .people: return "person.2.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

