//
//  RootView.swift
//  Bond
//
//  Main navigation container that handles app-level routing
//

import SwiftUI

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @EnvironmentObject private var premiumManager: PremiumManager

    // Celebration manager for success toasts
    @ObservedObject private var celebrationManager = CelebrationManager.shared

    var body: some View {
        ZStack {
            Group {
                if hasCompletedOnboarding {
                    MainTabView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 1.02)),
                            removal: .opacity
                        ))
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }
            .withOfflineBanner()
            .animation(.smoothSpring, value: hasCompletedOnboarding)

            // Global toast overlay
            ToastContainer(celebrationManager: celebrationManager)
        }
        .environmentObject(celebrationManager)
        .preferredColorScheme(.dark)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            // Refresh subscription status when app becomes active
            // This ensures status is current if user upgrades/cancels via Settings app
            Task {
                await premiumManager.checkSubscriptionStatus()
            }

            // Track app activity for smart notification throttling
            DailyNotificationManager.shared.recordAppOpened()
        }
        .onAppear {
            // Record initial app open
            DailyNotificationManager.shared.recordAppOpened()
        }
    }
}

#Preview {
    RootView()
        .environmentObject(PremiumManager.shared)
}
