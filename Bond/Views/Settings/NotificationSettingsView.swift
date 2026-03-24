//
//  NotificationSettingsView.swift
//  Bond
//
//  Settings for daily notification preferences
//

import SwiftUI

struct NotificationSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var dailyManager = DailyNotificationManager.shared
    @StateObject private var notificationService = NotificationService.shared

    @State private var showingPermissionAlert = false

    var body: some View {
        ZStack {
            Color.bondBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Header explanation
                    headerSection

                    // Daily reminders toggle
                    dailyRemindersSection

                    // Timing selection
                    if dailyManager.isEnabled {
                        timingSection
                    }

                    // Important dates section
                    importantDatesSection

                    // System settings link
                    systemSettingsSection
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Notifications Disabled", isPresented: $showingPermissionAlert) {
            Button("Open Settings") {
                notificationService.openSettings()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("To receive reminders, please enable notifications in Settings.")
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Stay connected without the noise")
                .font(.bondHeadline)
                .foregroundColor(.white)

            Text("We'll send gentle reminders to help you remember the little things. Only meaningful reminders.")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Daily Reminders Section

    private var dailyRemindersSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DAILY REMINDERS")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            Toggle(isOn: $dailyManager.isEnabled) {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.bondAccentTeal)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Daily check-ins")
                            .font(.bondBody)
                            .foregroundColor(.white)

                        Text("Gentle nudges to save memories")
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)
                    }
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: .bondAccentTeal))
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .onChange(of: dailyManager.isEnabled) { _, newValue in
                if newValue {
                    Task {
                        let status = await UNUserNotificationCenter.current().notificationSettings()
                        if status.authorizationStatus != .authorized {
                            dailyManager.isEnabled = false
                            showingPermissionAlert = true
                        }
                    }
                }
            }
        }
    }

    // MARK: - Timing Section

    private var timingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("REMINDER TIME")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(spacing: 8) {
                ForEach(NotificationTiming.allCases, id: \.self) { timing in
                    TimingOptionRow(
                        timing: timing,
                        isSelected: dailyManager.timing == timing,
                        onSelect: {
                            haptic(.light)
                            dailyManager.timing = timing
                        }
                    )
                }
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
        .animation(.easeInOut(duration: 0.2), value: dailyManager.isEnabled)
    }

    // MARK: - Important Dates Section

    private var importantDatesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("IMPORTANT DATES")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 20))
                        .foregroundColor(.bondAccentCoral)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Birthday & event reminders")
                            .font(.bondBody)
                            .foregroundColor(.white)

                        Text("Always enabled for dates you've saved")
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)
                    }

                    Spacer()

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.bondAccentTeal)
                }
            }
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - System Settings Section

    private var systemSettingsSection: some View {
        Button {
            notificationService.openSettings()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "gear")
                    .font(.system(size: 20))
                    .foregroundColor(.bondTextMuted)
                    .frame(width: 32)

                Text("System notification settings")
                    .font(.bondBody)
                    .foregroundColor(.bondTextSecondary)

                Spacer()

                Image(systemName: "arrow.up.forward")
                    .font(.system(size: 14))
                    .foregroundColor(.bondTextMuted)
            }
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

// MARK: - Timing Option Row

private struct TimingOptionRow: View {
    let timing: NotificationTiming
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Image(systemName: timing.icon)
                    .font(.system(size: 18))
                    .foregroundColor(isSelected ? .bondAccentTeal : .bondTextMuted)
                    .frame(width: 28)

                Text(timing.displayName)
                    .font(.bondBody)
                    .foregroundColor(isSelected ? .white : .bondTextSecondary)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.bondAccentTeal)
                }
            }
            .padding(16)
            .background(isSelected ? Color.bondAccentTeal.opacity(0.1) : Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.bondAccentTeal.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
    }
}

#Preview {
    NavigationStack {
        NotificationSettingsView()
    }
}
