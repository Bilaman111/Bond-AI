//
//  CustomerCenterView.swift
//  Bond
//
//  Subscription management view
//

import SwiftUI
import RevenueCat

struct CustomerCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var premiumManager: PremiumManager

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Subscription status
                        subscriptionStatusCard

                        // Management options
                        managementSection

                        // Help section
                        helpSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Manage Subscription")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.bondAccentTeal)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Subscription Status Card

    private var subscriptionStatusCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bond Pro")
                        .font(.bondHeadline)
                        .foregroundColor(.white)

                    Text(premiumManager.currentSubscriptionType.displayName)
                        .font(.bondCaption)
                        .foregroundColor(.bondAccentTeal)
                }

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                    Text("Active")
                        .font(.bondMicro)
                        .foregroundColor(.bondTextSecondary)
                }
            }

            if let expirationDate = premiumManager.expirationDate {
                HStack {
                    Image(systemName: premiumManager.willRenew ? "arrow.clockwise" : "calendar")
                        .font(.system(size: 14))
                        .foregroundColor(.bondTextMuted)

                    Text(premiumManager.willRenew
                         ? "Renews \(expirationDate.formatted(date: .long, time: .omitted))"
                         : "Expires \(expirationDate.formatted(date: .long, time: .omitted))")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)

                    Spacer()
                }
            }
        }
        .padding(20)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Management Section

    private var managementSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MANAGE")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(spacing: 0) {
                // Manage in App Store
                Button {
                    openAppStoreSubscriptions()
                } label: {
                    HStack(spacing: 16) {
                        Image(systemName: "creditcard.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.bondAccentTeal)
                            .frame(width: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Manage in App Store")
                                .font(.bondSubhead)
                                .foregroundColor(.white)

                            Text("Change plan or cancel subscription")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                        }

                        Spacer()

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 14))
                            .foregroundColor(.bondTextMuted)
                    }
                    .padding(16)
                }

                Divider()
                    .background(Color.bondBorder)
                    .padding(.leading, 64)

                // Restore Purchases
                Button {
                    Task {
                        try? await premiumManager.restorePurchases()
                    }
                } label: {
                    HStack(spacing: 16) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 18))
                            .foregroundColor(.bondAccentPurple)
                            .frame(width: 32)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Restore Purchases")
                                .font(.bondSubhead)
                                .foregroundColor(.white)

                            Text("Sync purchases across devices")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                        }

                        Spacer()

                        if premiumManager.isLoading {
                            ProgressView()
                                .tint(.bondTextMuted)
                        }
                    }
                    .padding(16)
                }
            }
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    // MARK: - Help Section

    private var helpSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HELP")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(spacing: 0) {
                Link(destination: URL(string: "mailto:support@bondapp.io")!) {
                    HStack(spacing: 16) {
                        Image(systemName: "envelope.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.bondAccentCoral)
                            .frame(width: 32)

                        Text("Contact Support")
                            .font(.bondSubhead)
                            .foregroundColor(.white)

                        Spacer()

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 14))
                            .foregroundColor(.bondTextMuted)
                    }
                    .padding(16)
                }

                Divider()
                    .background(Color.bondBorder)
                    .padding(.leading, 64)

                Link(destination: URL(string: "https://getbond.app/faq")!) {
                    HStack(spacing: 16) {
                        Image(systemName: "questionmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.bondTextMuted)
                            .frame(width: 32)

                        Text("FAQ")
                            .font(.bondSubhead)
                            .foregroundColor(.white)

                        Spacer()

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 14))
                            .foregroundColor(.bondTextMuted)
                    }
                    .padding(16)
                }
            }
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    // MARK: - Actions

    private func openAppStoreSubscriptions() {
        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
            openURL(url)
        }
    }
}

#Preview {
    CustomerCenterView()
        .environmentObject(PremiumManager.shared)
}
