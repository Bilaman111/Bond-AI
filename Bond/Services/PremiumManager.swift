//
//  PremiumManager.swift
//  Bond
//
//  Manages premium subscription state using RevenueCat
//  Free tier: 1 person with full access to all features
//  Pro tier: Unlimited people
//

import Foundation
import SwiftUI
import RevenueCat
import TikTokBusinessSDK

class PremiumManager: NSObject, ObservableObject {
    static let shared = PremiumManager()

    // MARK: - RevenueCat Configuration
    static let entitlementID = "Bond Pro"

    // MARK: - Published Properties
    @Published var isPremium: Bool = false
    @Published var offerings: Offerings?
    @Published var customerInfo: CustomerInfo?
    @Published var isLoading: Bool = false
    @Published var purchaseError: String?

    // MARK: - Free Tier Limit
    /// Free users can have exactly 1 person profile
    static let freePeopleLimit = 1

    // MARK: - Fallback Display Prices
    /// Shown when RevenueCat packages are unavailable
    static let fallbackMonthlyPrice = "$8.99"
    static let fallbackYearlyPrice = "$59.99"

    // MARK: - Subscription Type
    enum SubscriptionType: String {
        case free = "Free"
        case monthly = "Monthly"
        case yearly = "Yearly"
        case lifetime = "Lifetime"

        var displayName: String {
            switch self {
            case .free: return "Free Plan"
            case .monthly: return "Bond Pro Monthly"
            case .yearly: return "Bond Pro Yearly"
            case .lifetime: return "Bond Pro Lifetime"
            }
        }
    }

    var currentSubscriptionType: SubscriptionType {
        guard let info = customerInfo,
              let entitlement = info.entitlements[Self.entitlementID],
              entitlement.isActive else {
            return .free
        }

        let productID = entitlement.productIdentifier
        if productID.contains("lifetime") {
            return .lifetime
        } else if productID.contains("yearly") || productID.contains("annual") {
            return .yearly
        } else if productID.contains("monthly") {
            return .monthly
        }
        return .monthly
    }

    private override init() {
        super.init()
    }

    // MARK: - RevenueCat Methods

    /// Load available offerings from RevenueCat with retry logic
    func loadOfferings(retryCount: Int = 0) async {
        // Only show loading on first attempt
        if retryCount == 0 {
            isLoading = true
            purchaseError = nil
        }

        do {
            offerings = try await Purchases.shared.offerings()
            AppLogger.info("Loaded offerings: \(offerings?.current?.identifier ?? "none")", category: AppLogger.app)
        } catch {
            AppLogger.error("Failed to load offerings (attempt \(retryCount + 1)): \(error)", category: AppLogger.app)
            purchaseError = "Failed to load subscription options"
        }

        // Retry if offerings or current offering is nil and we have retries left
        if (offerings == nil || offerings?.current == nil) && retryCount < 3 {
            AppLogger.info("Retrying loadOfferings in 1 second (attempt \(retryCount + 2)/4)", category: AppLogger.app)
            try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second delay
            await loadOfferings(retryCount: retryCount + 1)
            return
        }

        isLoading = false
    }

    /// Purchase a package
    func purchase(package: Package) async throws {
        isLoading = true
        purchaseError = nil

        defer { isLoading = false }

        let planName = package.packageType == .annual ? "yearly" : "monthly"
        let priceString = package.localizedPriceString

        // Track purchase started
        AnalyticsService.shared.trackPurchase(outcome: "started", plan: planName, price: priceString)

        do {
            let result = try await Purchases.shared.purchase(package: package)

            if result.userCancelled {
                // Track cancellation
                AnalyticsService.shared.trackPurchase(outcome: "cancelled", plan: planName)
                return
            }

            customerInfo = result.customerInfo
            updatePremiumStatus(from: result.customerInfo)

            // Track TikTok Subscribe event
            trackTikTokPurchase(package: package)

            // Track purchase completed
            AnalyticsService.shared.trackPurchase(outcome: "completed", plan: planName, price: priceString)

            haptic(.success)
        } catch {
            purchaseError = error.localizedDescription
            // Track purchase failed
            AnalyticsService.shared.trackPurchase(outcome: "failed", plan: planName, error: error.localizedDescription)
            haptic(.error)
            throw error
        }
    }

    /// Restore previous purchases
    func restorePurchases() async throws {
        isLoading = true
        purchaseError = nil

        defer { isLoading = false }

        // Track restore started
        AnalyticsService.shared.track(.restoreStarted)

        do {
            customerInfo = try await Purchases.shared.restorePurchases()
            updatePremiumStatus(from: customerInfo)

            // Track restore completed
            AnalyticsService.shared.track(.restoreCompleted, properties: ["has_premium": isPremium])

            if isPremium {
                haptic(.success)
            }
        } catch {
            purchaseError = "Failed to restore purchases"
            throw error
        }
    }

    /// Check current subscription status
    func checkSubscriptionStatus() async {
        do {
            customerInfo = try await Purchases.shared.customerInfo()
            updatePremiumStatus(from: customerInfo)
        } catch {
            AppLogger.error("Failed to check subscription status", category: AppLogger.app)
        }
    }

    /// Update premium status based on customer info
    private func updatePremiumStatus(from info: CustomerInfo?) {
        isPremium = info?.entitlements[Self.entitlementID]?.isActive == true
    }

    // MARK: - TikTok Event Tracking

    /// Track subscription purchase event to TikTok
    private func trackTikTokPurchase(package: Package) {
        // Track a simple purchase event
        let purchaseEvent = TikTokBaseEvent(eventName: "Purchase")
        TikTokBusiness.trackTTEvent(purchaseEvent)

        // Also track Subscribe event
        let subscribeEvent = TikTokBaseEvent(eventName: "Subscribe")
        TikTokBusiness.trackTTEvent(subscribeEvent)

        #if DEBUG
        print("TikTok: Tracked purchase event for \(package.storeProduct.productIdentifier)")
        #endif
    }

    // MARK: - Convenience Properties

    var availablePackages: [Package] {
        offerings?.current?.availablePackages ?? []
    }

    var monthlyPackage: Package? {
        offerings?.current?.monthly
    }

    var annualPackage: Package? {
        offerings?.current?.annual
    }

    var lifetimePackage: Package? {
        offerings?.current?.lifetime
    }

    /// Display price for monthly - uses fallback if RevenueCat unavailable
    var monthlyPriceDisplay: String {
        monthlyPackage?.storeProduct.localizedPriceString ?? Self.fallbackMonthlyPrice
    }

    /// Display price for yearly - uses fallback if RevenueCat unavailable
    var yearlyPriceDisplay: String {
        annualPackage?.storeProduct.localizedPriceString ?? Self.fallbackYearlyPrice
    }

    var hasActiveSubscription: Bool {
        customerInfo?.entitlements[Self.entitlementID]?.isActive == true
    }

    var expirationDate: Date? {
        customerInfo?.entitlements[Self.entitlementID]?.expirationDate
    }

    var willRenew: Bool {
        customerInfo?.entitlements[Self.entitlementID]?.willRenew == true
    }

    // MARK: - Feature Access

    /// Check if user can add a new person (the ONLY gated feature)
    /// Free users: can have 1 person
    /// Pro users: unlimited people
    func canAddPerson(currentCount: Int) -> Bool {
        if isPremium { return true }
        return currentCount < PremiumManager.freePeopleLimit
    }

    /// Returns true if adding a person requires Pro upgrade
    func requiresProToAddPerson(currentCount: Int) -> Bool {
        return !canAddPerson(currentCount: currentCount)
    }

    // MARK: - Premium Features Display

    struct PremiumFeature: Identifiable {
        let id = UUID()
        let icon: String
        let color: Color
        let title: String
        let description: String
    }

    /// Features shown on paywall - emphasizing unlimited people as the main benefit
    static let premiumFeatures: [PremiumFeature] = [
        PremiumFeature(
            icon: "person.3.fill",
            color: .bondAccentPurple,
            title: "Unlimited People",
            description: "Track all your relationships"
        ),
        PremiumFeature(
            icon: "brain.head.profile",
            color: .bondAccentCoral,
            title: "Memories",
            description: "Save details that matter"
        ),
        PremiumFeature(
            icon: "sparkles",
            color: .bondAccentTeal,
            title: "Smart Suggestions",
            description: "Help with all your messages"
        ),
        PremiumFeature(
            icon: "lightbulb.fill",
            color: .bondAccentBlue,
            title: "Date Ideas",
            description: "Personalized for each person"
        ),
        PremiumFeature(
            icon: "bell.badge.fill",
            color: .orange,
            title: "Reminders",
            description: "Never miss important dates"
        )
    ]
}

// MARK: - PurchasesDelegate

extension PremiumManager: PurchasesDelegate {
    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        Task { @MainActor in
            self.customerInfo = customerInfo
            self.updatePremiumStatus(from: customerInfo)
        }
    }
}

