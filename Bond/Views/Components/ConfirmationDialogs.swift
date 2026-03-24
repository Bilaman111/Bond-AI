//
//  ConfirmationDialogs.swift
//  Bond
//
//  Reusable confirmation dialog helpers for destructive actions
//

import SwiftUI

// MARK: - Delete Confirmation

struct DeleteConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let title: String
    let message: String
    let onDelete: () -> Void

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                title,
                isPresented: $isPresented,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    haptic(.warning)
                    onDelete()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(message)
            }
    }
}

extension View {
    func deleteConfirmation(
        isPresented: Binding<Bool>,
        title: String,
        message: String,
        onDelete: @escaping () -> Void
    ) -> some View {
        modifier(DeleteConfirmation(
            isPresented: isPresented,
            title: title,
            message: message,
            onDelete: onDelete
        ))
    }

    func deletePersonConfirmation(
        isPresented: Binding<Bool>,
        personName: String,
        onDelete: @escaping () -> Void
    ) -> some View {
        deleteConfirmation(
            isPresented: isPresented,
            title: "Delete \(personName)?",
            message: "This will permanently delete all memories and dates for this person.",
            onDelete: onDelete
        )
    }

    func deleteMemoryConfirmation(
        isPresented: Binding<Bool>,
        onDelete: @escaping () -> Void
    ) -> some View {
        deleteConfirmation(
            isPresented: isPresented,
            title: "Delete Note?",
            message: "This note will be permanently deleted.",
            onDelete: onDelete
        )
    }

    func deleteDateConfirmation(
        isPresented: Binding<Bool>,
        dateTitle: String,
        onDelete: @escaping () -> Void
    ) -> some View {
        deleteConfirmation(
            isPresented: isPresented,
            title: "Delete \(dateTitle)?",
            message: "This date and its reminders will be permanently deleted.",
            onDelete: onDelete
        )
    }

    func removeFavoriteConfirmation(
        isPresented: Binding<Bool>,
        onRemove: @escaping () -> Void
    ) -> some View {
        modifier(RemoveConfirmation(
            isPresented: isPresented,
            title: "Remove from favorites?",
            message: "This suggestion will be removed from your favorites.",
            actionTitle: "Remove",
            onAction: onRemove
        ))
    }
}

// MARK: - Remove Confirmation (Non-destructive variant)

struct RemoveConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let title: String
    let message: String
    let actionTitle: String
    let onAction: () -> Void

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                title,
                isPresented: $isPresented,
                titleVisibility: .visible
            ) {
                Button(actionTitle, role: .destructive) {
                    haptic(.medium)
                    onAction()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(message)
            }
    }
}

// MARK: - Discard Changes Confirmation

struct DiscardChangesConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let onDiscard: () -> Void

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "Discard Changes?",
                isPresented: $isPresented,
                titleVisibility: .visible
            ) {
                Button("Discard", role: .destructive) {
                    onDiscard()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your changes will be lost.")
            }
    }
}

extension View {
    func discardChangesConfirmation(
        isPresented: Binding<Bool>,
        onDiscard: @escaping () -> Void
    ) -> some View {
        modifier(DiscardChangesConfirmation(
            isPresented: isPresented,
            onDiscard: onDiscard
        ))
    }
}

// MARK: - Reset Data Confirmation

struct ResetDataConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let onReset: () -> Void

    func body(content: Content) -> some View {
        content
            .alert("Reset All Data?", isPresented: $isPresented) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    haptic(.warning)
                    onReset()
                }
            } message: {
                Text("This will permanently delete all your data including people, memories, and settings. This action cannot be undone.")
            }
    }
}

extension View {
    func resetDataConfirmation(
        isPresented: Binding<Bool>,
        onReset: @escaping () -> Void
    ) -> some View {
        modifier(ResetDataConfirmation(
            isPresented: isPresented,
            onReset: onReset
        ))
    }
}

// MARK: - Sign Out Confirmation

struct SignOutConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let onSignOut: () -> Void

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "Sign Out?",
                isPresented: $isPresented,
                titleVisibility: .visible
            ) {
                Button("Sign Out", role: .destructive) {
                    onSignOut()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You can sign back in anytime to access your data.")
            }
    }
}

extension View {
    func signOutConfirmation(
        isPresented: Binding<Bool>,
        onSignOut: @escaping () -> Void
    ) -> some View {
        modifier(SignOutConfirmation(
            isPresented: isPresented,
            onSignOut: onSignOut
        ))
    }
}
