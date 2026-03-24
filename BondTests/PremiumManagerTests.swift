//
//  PremiumManagerTests.swift
//  BondTests
//
//  Unit tests for PremiumManager
//

import Testing
import Foundation
@testable import Bond

struct PremiumManagerTests {

    // MARK: - Free Tier Limit Tests

    @Test func freeTierLimits() {
        #expect(PremiumManager.freePeopleLimit == 1)
        #expect(PremiumManager.freeSuggestionsPerDay == 5)
        #expect(PremiumManager.freeAIRequestsPerDay == 3)
    }

    // MARK: - Subscription Type Tests

    @Test func subscriptionTypeDisplayNames() {
        #expect(PremiumManager.SubscriptionType.free.displayName == "Free Plan")
        #expect(PremiumManager.SubscriptionType.monthly.displayName == "Bond Pro Monthly")
        #expect(PremiumManager.SubscriptionType.yearly.displayName == "Bond Pro Yearly")
        #expect(PremiumManager.SubscriptionType.lifetime.displayName == "Bond Pro Lifetime")
    }

    @Test func subscriptionTypeRawValues() {
        #expect(PremiumManager.SubscriptionType.free.rawValue == "Free")
        #expect(PremiumManager.SubscriptionType.monthly.rawValue == "Monthly")
        #expect(PremiumManager.SubscriptionType.yearly.rawValue == "Yearly")
        #expect(PremiumManager.SubscriptionType.lifetime.rawValue == "Lifetime")
    }

    // MARK: - Premium Feature Tests

    @Test func premiumFeaturesCount() {
        #expect(PremiumManager.premiumFeatures.count == 6)
    }

    @Test func premiumFeaturesHaveTitles() {
        for feature in PremiumManager.premiumFeatures {
            #expect(!feature.title.isEmpty)
            #expect(!feature.description.isEmpty)
            #expect(!feature.icon.isEmpty)
        }
    }

    @Test func premiumFeatureUnlimitedPeopleExists() {
        let feature = PremiumManager.premiumFeatures.first { $0.title.contains("Unlimited People") }
        #expect(feature != nil)
        #expect(feature?.freeLimit == "1 person")
    }

    @Test func premiumFeatureUnlimitedSuggestionsExists() {
        let feature = PremiumManager.premiumFeatures.first { $0.title.contains("Unlimited AI") }
        #expect(feature != nil)
        #expect(feature?.freeLimit == "5/day")
    }

    @Test func premiumFeatureChatAssistExists() {
        let feature = PremiumManager.premiumFeatures.first { $0.title.contains("Chat Assist") }
        #expect(feature != nil)
        #expect(feature?.freeLimit == "3/day")
    }

    @Test func premiumFeatureCloudSyncExists() {
        let feature = PremiumManager.premiumFeatures.first { $0.title.contains("Cloud Sync") }
        #expect(feature != nil)
        #expect(feature?.freeLimit == nil)  // No free limit mentioned for cloud sync
    }

    // MARK: - Entitlement ID Test

    @Test func entitlementID() {
        #expect(PremiumManager.entitlementID == "Bond Pro")
    }
}

// MARK: - Feature Gating Logic Tests

struct FeatureGatingTests {

    @Test @MainActor func canAddPersonWhenUnderLimit() async {
        let manager = PremiumManager.shared

        // Free user with 0 people should be able to add
        let canAdd = manager.canAddPerson(currentCount: 0)
        #expect(canAdd == true)
    }

    @Test @MainActor func cannotAddPersonWhenAtLimit() async {
        let manager = PremiumManager.shared

        // Skip if user is premium
        if manager.isPremium { return }

        // Free user at limit (1 person) should not be able to add more
        let canAdd = manager.canAddPerson(currentCount: 1)
        #expect(canAdd == false)
    }

    @Test @MainActor func cannotAddPersonWhenOverLimit() async {
        let manager = PremiumManager.shared

        // Skip if user is premium
        if manager.isPremium { return }

        // Free user over limit should not be able to add
        let canAdd = manager.canAddPerson(currentCount: 5)
        #expect(canAdd == false)
    }
}
