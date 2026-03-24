//
//  AppearanceManager.swift
//  Bond
//
//  Manages app appearance settings - Dark mode only for now
//

import SwiftUI

@MainActor
final class AppearanceManager: ObservableObject {
    static let shared = AppearanceManager()

    // Always dark mode for now
    var preferredColorScheme: ColorScheme? {
        .dark
    }

    private init() {}
}

// MARK: - View Extension

extension View {
    func withAppearanceManager(_ manager: AppearanceManager) -> some View {
        self.preferredColorScheme(manager.preferredColorScheme)
    }
}
