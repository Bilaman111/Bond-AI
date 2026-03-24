//
//  SuccessToast.swift
//  Bond
//
//  Minimal toast notification at top of screen for celebration feedback
//

import SwiftUI

struct ToastConfig: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let icon: String
    let hapticType: HapticType

    static func == (lhs: ToastConfig, rhs: ToastConfig) -> Bool {
        lhs.id == rhs.id
    }

    // MARK: - Preset Toasts
    static let firstPersonAdded = ToastConfig(
        message: "Great start! Your first connection.",
        icon: "person.crop.circle.badge.checkmark",
        hapticType: .success
    )

    static let firstMemoryAdded = ToastConfig(
        message: "Saved! Bond remembers now.",
        icon: "brain.head.profile",
        hapticType: .success
    )

    static let importantDateAdded = ToastConfig(
        message: "You'll never forget this.",
        icon: "calendar.badge.checkmark",
        hapticType: .success
    )

    static let memoryAdded = ToastConfig(
        message: "Memory saved",
        icon: "checkmark.circle.fill",
        hapticType: .light
    )

    static let reminderCreated = ToastConfig(
        message: "Reminder set",
        icon: "bell.badge.fill",
        hapticType: .success
    )
}

struct SuccessToast: View {
    let config: ToastConfig
    let onDismiss: () -> Void

    @State private var isVisible = false
    @State private var offset: CGFloat = -100

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: config.icon)
                .font(.system(size: 20))
                .foregroundColor(.bondAccentTeal)

            Text(config.message)
                .font(.bondSubhead)
                .foregroundColor(.white)

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.bondCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.3), radius: 20, y: 10)
        )
        .padding(.horizontal, 20)
        .offset(y: offset)
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            haptic(config.hapticType)

            withAnimation(.smoothSpring) {
                isVisible = true
                offset = 0
            }

            // Auto-dismiss after 2.5 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                dismiss()
            }
        }
        .onTapGesture {
            dismiss()
        }
    }

    private func dismiss() {
        withAnimation(.smoothSpring) {
            isVisible = false
            offset = -100
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDismiss()
        }
    }
}

// MARK: - Toast Container View
struct ToastContainer: View {
    @ObservedObject var celebrationManager: CelebrationManager

    var body: some View {
        VStack {
            if let toast = celebrationManager.currentToast {
                SuccessToast(config: toast) {
                    celebrationManager.dismissToast()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            Spacer()
        }
        .animation(.smoothSpring, value: celebrationManager.currentToast)
    }
}

#Preview {
    ZStack {
        Color.bondBackground.ignoresSafeArea()

        VStack {
            SuccessToast(config: .firstPersonAdded, onDismiss: {})
                .padding(.top, 60)

            Spacer()
        }
    }
}
