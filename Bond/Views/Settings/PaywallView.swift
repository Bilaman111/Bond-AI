//
//  PaywallView.swift
//  Bond
//
//  Bond Pro subscription paywall
//

import SwiftUI
import RevenueCat

struct BondPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var premiumManager: PremiumManager
    @State private var selectedPlan: SubscriptionPlan = .yearly
    @State private var isLoading = false
    @State private var showingError = false
    @State private var errorMessage = ""

    enum SubscriptionPlan: String, CaseIterable {
        case monthly = "Monthly"
        case yearly = "Yearly"

        var period: String {
            switch self {
            case .monthly: return "/month"
            case .yearly: return "/year"
            }
        }

        var savings: String? {
            switch self {
            case .monthly: return nil
            case .yearly: return "Save 44%"
            }
        }
    }

    /// Get the display price for a plan (uses fallback prices if RevenueCat unavailable)
    private func priceFor(_ plan: SubscriptionPlan) -> String {
        switch plan {
        case .monthly:
            return premiumManager.monthlyPriceDisplay
        case .yearly:
            return premiumManager.yearlyPriceDisplay
        }
    }

    /// Check if prices are loaded from RevenueCat
    private var pricesLoaded: Bool {
        premiumManager.monthlyPackage != nil || premiumManager.annualPackage != nil
    }

    var body: some View {
        ZStack {
            Color.bondBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header with close button
                HStack {
                    Button {
                        haptic(.light)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.bondTextSecondary)
                            .frame(width: 44, height: 44)
                            .background(Color.bondCard)
                            .clipShape(Circle())
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Hero
                        heroSection

                        // Features
                        featuresSection

                        // Pricing
                        pricingSection

                        // CTA
                        ctaSection

                        // Legal
                        legalSection
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await premiumManager.loadOfferings()
        }
        .onAppear {
            AnalyticsService.shared.trackPaywallViewed(source: "settings")
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    // MARK: - Hero Section
    private var heroSection: some View {
        VStack(spacing: 16) {
            Image("bond_logo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 90, height: 90)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: .bondAccentTeal.opacity(0.4), radius: 15)
                .padding(.top, 10)

            VStack(spacing: 6) {
                Text("Bond Pro")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("Add unlimited people to your circle")
                    .font(.bondBody)
                    .foregroundColor(.bondTextSecondary)
            }
        }
    }

    // MARK: - Features Section
    private var featuresSection: some View {
        VStack(spacing: 10) {
            ForEach(PremiumManager.premiumFeatures) { feature in
                HStack(spacing: 12) {
                    Image(systemName: feature.icon)
                        .font(.system(size: 18))
                        .foregroundColor(feature.color)
                        .frame(width: 36, height: 36)
                        .background(feature.color.opacity(0.15))
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 1) {
                        Text(feature.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)

                        Text(feature.description)
                            .font(.system(size: 12))
                            .foregroundColor(.bondTextMuted)
                    }

                    Spacer()

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.bondAccentTeal)
                }
                .padding(12)
                .background(Color.bondCard)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Pricing Section
    private var pricingSection: some View {
        VStack(spacing: 10) {
            ForEach(SubscriptionPlan.allCases, id: \.self) { plan in
                pricingCard(plan: plan)
            }
        }
        .padding(.horizontal, 20)
    }

    private func pricingCard(plan: SubscriptionPlan) -> some View {
        let isSelected = selectedPlan == plan
        let displayPrice = priceFor(plan)

        return Button {
            haptic(.selection)
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedPlan = plan
            }
            AnalyticsService.shared.trackPlanSelected(plan: plan.rawValue.lowercased(), price: displayPrice)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(plan.rawValue)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)

                        if let savings = plan.savings {
                            Text(savings)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.bondAccentTeal)
                                .clipShape(Capsule())
                        }
                    }

                    if plan == .yearly {
                        Text("Best Value")
                            .font(.system(size: 11))
                            .foregroundColor(.bondAccentTeal)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(displayPrice)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(plan.period)
                        .font(.system(size: 12))
                        .foregroundColor(.bondTextMuted)
                }
            }
            .padding(16)
            .background(
                isSelected
                    ? LinearGradient(
                        colors: [Color.bondAccentPurple.opacity(0.2), Color.bondAccentTeal.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    : LinearGradient(colors: [Color.bondCard], startPoint: .top, endPoint: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(
                        isSelected
                            ? LinearGradient(
                                colors: [.bondAccentPurple, .bondAccentTeal],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            : LinearGradient(colors: [Color.bondBorder], startPoint: .top, endPoint: .bottom),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - CTA Section
    private var ctaSection: some View {
        VStack(spacing: 12) {
            Button {
                haptic(.medium)
                Task {
                    await purchase()
                }
            } label: {
                HStack(spacing: 8) {
                    if isLoading {
                        ProgressView()
                            .tint(.black)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 16))
                        Text("Continue")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 26))
            }
            .disabled(isLoading)
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Legal Section
    private var legalSection: some View {
        VStack(spacing: 14) {
            // Subscription terms box
            VStack(spacing: 8) {
                Text("Subscription Terms")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.bondTextSecondary)

                Text("Payment will be charged to your Apple ID account at confirmation of purchase. Subscription automatically renews unless canceled at least 24 hours before the end of the current period. Your account will be charged for renewal within 24 hours prior to the end of the current period. You can manage and cancel your subscription in your App Store account settings.")
                    .font(.system(size: 11))
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .background(Color.bondCard.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 20)

            // Restore and links
            HStack(spacing: 20) {
                Button {
                    Task {
                        await restorePurchases()
                    }
                } label: {
                    Text("Restore Purchases")
                        .font(.system(size: 13))
                        .foregroundColor(.bondTextSecondary)
                }

                Link("Terms", destination: URL(string: "https://getbond.app/terms")!)
                    .font(.system(size: 13))
                    .foregroundColor(.bondTextMuted)

                Link("Privacy", destination: URL(string: "https://getbond.app/privacy")!)
                    .font(.system(size: 13))
                    .foregroundColor(.bondTextMuted)
            }
        }
        .padding(.top, 8)
    }

    // MARK: - Actions
    private func purchase() async {
        let package: Package? = {
            switch selectedPlan {
            case .monthly:
                return premiumManager.monthlyPackage
            case .yearly:
                return premiumManager.annualPackage
            }
        }()

        guard let package = package else {
            errorMessage = "Subscriptions are being set up. Please try again later."
            showingError = true
            return
        }

        isLoading = true
        do {
            try await premiumManager.purchase(package: package)
            haptic(.success)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
        isLoading = false
    }

    private func restorePurchases() async {
        isLoading = true
        do {
            try await premiumManager.restorePurchases()
            if premiumManager.isPremium {
                haptic(.success)
                dismiss()
            }
        } catch {
            errorMessage = "Could not restore purchases. Please try again."
            showingError = true
        }
        isLoading = false
    }
}

#Preview {
    BondPaywallView()
        .environmentObject(PremiumManager.shared)
}
