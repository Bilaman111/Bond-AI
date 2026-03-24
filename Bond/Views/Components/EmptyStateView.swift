//
//  EmptyStateView.swift
//  Bond
//
//  Reusable empty state component for consistent empty states across the app
//

import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 24) {
            // Icon with gradient background
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.bondAccentTeal.opacity(0.2), Color.bondAccentCoral.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)

                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundColor(.bondTextMuted)
            }

            VStack(spacing: 8) {
                Text(title)
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text(message)
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }

            if let actionTitle, let action {
                Button {
                    haptic(.medium)
                    action()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                        Text(actionTitle)
                    }
                    .font(.bondSubhead)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .frame(height: 56)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 28)
                                .fill(LinearGradient.bondGradientBorder)
                                .padding(1)
                            RoundedRectangle(cornerRadius: 27)
                                .fill(Color.bondBackground)
                                .padding(2)
                        }
                    )
                }
                .premiumButton()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

// MARK: - Preset Empty States

extension EmptyStateView {
    static func noPeople(action: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "person.2.fill",
            title: "Add someone you care about",
            message: "Start building meaningful connections",
            actionTitle: "Add Person",
            action: action
        )
    }

    static func noUpcomingDates() -> EmptyStateView {
        EmptyStateView(
            icon: "bell.slash",
            title: "No upcoming dates",
            message: "Add important dates to people\nto see them here"
        )
    }

    static func noFavorites() -> EmptyStateView {
        EmptyStateView(
            icon: "star.fill",
            title: "No favorites yet",
            message: "When you get a great suggestion,\ntap the star to save it here"
        )
    }

    static func noMemories(action: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "brain.head.profile",
            title: "Nothing to remember yet",
            message: "Add their favorite things, pet peeves, and little details.\nThe more you save, the better your suggestions become.",
            actionTitle: "Add Something",
            action: action
        )
    }

    static func noImportantDates(action: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "calendar",
            title: "No important dates",
            message: "Add birthdays, anniversaries,\nand other special dates",
            actionTitle: "Add Date",
            action: action
        )
    }

    static func noSearchResults(query: String) -> EmptyStateView {
        EmptyStateView(
            icon: "magnifyingglass",
            title: "No results found",
            message: "No matches for \"\(query)\""
        )
    }

    static func noSavedSuggestions(category: String) -> EmptyStateView {
        EmptyStateView(
            icon: "magnifyingglass",
            title: "No \(category.lowercased()) saved",
            message: "Save suggestions to see them here"
        )
    }

    static func offline() -> EmptyStateView {
        EmptyStateView(
            icon: "wifi.slash",
            title: "You're offline",
            message: "Check your internet connection\nand try again"
        )
    }

    static func error(message: String, action: (() -> Void)? = nil) -> EmptyStateView {
        EmptyStateView(
            icon: "exclamationmark.triangle",
            title: "Something went wrong",
            message: message,
            actionTitle: action != nil ? "Try Again" : nil,
            action: action
        )
    }
}

#Preview {
    ZStack {
        Color.bondBackground.ignoresSafeArea()
        EmptyStateView.noPeople {}
    }
}
