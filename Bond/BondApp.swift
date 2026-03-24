//
//  BondApp.swift
//  Bond
//
//  Created by Bila on 2025-12-24.
//

import SwiftUI
import SwiftData
import RevenueCat

@main
struct BondApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    let modelContainer: ModelContainer

    init() {
        // Configure RevenueCat with production API key
        #if DEBUG
        Purchases.logLevel = .debug  // Enable debug logging to diagnose pricing issues
        #else
        Purchases.logLevel = .error
        #endif
        Purchases.configure(withAPIKey: "appl_mvMXKXVvfevFiITyzZVDiSomCIU")
        Purchases.shared.delegate = PremiumManager.shared

        // TikTok SDK is initialized in AppDelegate - attribution tracked independently

        // Initialize SwiftData with local storage
        let schema = Schema([
            Person.self,
            Memory.self,
            ImportantDate.self,
            SavedSuggestion.self,
            UserProfile.self,
            CustomReminder.self
        ])

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )

        do {
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            modelContainer = try! ModelContainer(
                for: schema,
                configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
            )
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(PremiumManager.shared)
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { oldPhase, newPhase in
            switch newPhase {
            case .active:
                AnalyticsService.shared.startSession()
            case .background:
                AnalyticsService.shared.endSession()
            default:
                break
            }
        }
    }
}
