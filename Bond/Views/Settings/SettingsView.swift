//
//  SettingsView.swift
//  Bond
//
//  Premium settings experience - Unicorn Edition
//

import SwiftUI
import SwiftData
import StoreKit
import RevenueCat
import RevenueCatUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var premiumManager: PremiumManager
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("crashReportingEnabled") private var crashReportingEnabled = true
    @Query private var profiles: [UserProfile]

    @State private var showingSubscription = false
    @State private var showingEditProfile = false
    @State private var showingPrivacyPolicy = false
    @State private var showingCustomerCenter = false
    @State private var showingDeleteConfirmation = false
    @State private var isDeleting = false
    @State private var isExporting = false
    @State private var exportURL: URL?
    @State private var showingExportSheet = false
    @State private var isAnimating = false

    private var currentProfile: UserProfile? {
        profiles.first
    }

    var body: some View {
        GeometryReader { geometry in
            let isIPad = geometry.size.width > 600
            let maxContentWidth: CGFloat = isIPad ? 600 : .infinity

            ZStack {
                // Premium gradient background
                backgroundGradient
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 28) {
                        // Animated header
                        headerSection
                            .scaleFadeIn(delay: 0.05)

                        // Premium profile card
                        profileCard
                            .scaleFadeIn(delay: 0.1)

                        // Pro education banner for free users
                        if !premiumManager.isPremium {
                            proEducationBanner
                                .scaleFadeIn(delay: 0.12)
                        }

                        // Bond Pro subscription card
                        subscriptionCard
                            .scaleFadeIn(delay: 0.15)

                        // Settings sections
                        settingsSections
                            .scaleFadeIn(delay: 0.2)

                        // App info footer
                        appInfoSection
                            .scaleFadeIn(delay: 0.25)
                    }
                    .frame(maxWidth: maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 120)
                }
            }
        }
        .sheet(isPresented: $showingSubscription) {
            BouncySheetContent {
                BondPaywallView()
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingEditProfile) {
            if let profile = currentProfile {
                BouncySheetContent {
                    EditProfileView(profile: profile)
                }
                .presentationCornerRadius(32)
            }
        }
        .sheet(isPresented: $showingPrivacyPolicy) {
            BouncySheetContent {
                PrivacyPolicyView()
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingCustomerCenter) {
            BouncySheetContent {
                CustomerCenterView()
            }
            .presentationCornerRadius(32)
        }
        .alert("Delete Account", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete Everything", role: .destructive) {
                deleteAllData()
            }
        } message: {
            Text("This will permanently delete all your data including your profile, people, memories, and important dates. This action cannot be undone.")
        }
        .sheet(isPresented: $showingExportSheet) {
            if let url = exportURL {
                ShareSheet(activityItems: [url])
            }
        }
        .onAppear {
            ensureProfileExists()
            withAnimation(.smoothSpring) {
                isAnimating = true
            }
        }
    }

    // MARK: - Background
    private var backgroundGradient: some View {
        ZStack {
            Color.bondBackground

            // Subtle gradient orbs for premium feel
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.bondAccentPurple.opacity(0.15), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 200
                    )
                )
                .frame(width: 400, height: 400)
                .offset(x: -100, y: -200)
                .blur(radius: 60)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.bondAccentTeal.opacity(0.1), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 200
                    )
                )
                .frame(width: 400, height: 400)
                .offset(x: 150, y: 400)
                .blur(radius: 60)
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Settings")
                    .font(.bondTitle1)
                    .foregroundColor(.white)

                Text("Customize your experience.")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }

            Spacer()

            // Animated logo icon
            BondLogoIcon(size: 36)
                .opacity(0.6)
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: - Profile Card
    private var profileCard: some View {
        Button {
            haptic(.light)
            showingEditProfile = true
        } label: {
            HStack(spacing: 16) {
                // Profile photo with glow
                ZStack {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [.bondAccentTeal, .bondAccentPurple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: 76, height: 76)

                    if let photoData = currentProfile?.photoData,
                       let uiImage = UIImage(data: photoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 68, height: 68)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.bondAccentPurple.opacity(0.3), .bondAccentCoral.opacity(0.2)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 68, height: 68)
                            .overlay(
                                Text(currentProfile?.initials ?? "U")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                            )
                    }
                }
                .shadow(color: .bondAccentTeal.opacity(0.3), radius: 10)

                // Profile info
                VStack(alignment: .leading, spacing: 6) {
                    Text(currentProfile?.name ?? "Your Profile")
                        .font(.bondHeadline)
                        .foregroundColor(.white)

                    HStack(spacing: 8) {
                        if let zodiac = currentProfile?.zodiacSign, zodiac != .unknown {
                            HStack(spacing: 4) {
                                Text(zodiac.symbol)
                                    .font(.system(size: 12))
                                Text(zodiac.rawValue)
                                    .font(.bondMicro)
                            }
                            .foregroundColor(.bondAccentPurple)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.bondAccentPurple.opacity(0.15))
                            .clipShape(Capsule())
                        }

                        if let age = currentProfile?.age {
                            Text("\(age) yrs")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                        }
                    }
                }

                Spacer()

                // Edit arrow
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.bondTextMuted)
            }
            .padding(20)
            .background(
                LinearGradient(
                    colors: [Color.bondCard, Color.bondCard.opacity(0.8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.1), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
        }
        .premiumButton()
        .padding(.horizontal, 16)
    }

    // MARK: - Pro Education Banner
    private var proEducationBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 14))
                .foregroundColor(.bondAccentTeal)

            Text("Free plan includes 1 person. Upgrade for unlimited.")
                .font(.bondCaption)
                .foregroundColor(.bondTextSecondary)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.bondAccentTeal.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondAccentTeal.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal, 16)
    }

    // MARK: - Subscription Card
    private var subscriptionCard: some View {
        Group {
            if premiumManager.isPremium {
                // Premium user - show active subscription with manage option
                premiumActiveCard
            } else {
                // Free user - show upgrade prompt
                upgradeCard
            }
        }
        .padding(.horizontal, 16)
    }

    private var premiumActiveCard: some View {
        VStack(spacing: 0) {
            // Premium header with logo
            HStack {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.bondAccentTeal, .bondAccentPurple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)

                        Image("bond_logo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 28, height: 28)
                    }
                    .shadow(color: .bondAccentTeal.opacity(0.4), radius: 8)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("BOND PRO")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .tracking(2)
                            .foregroundColor(.white)

                        Text(premiumManager.currentSubscriptionType.displayName)
                            .font(.bondMicro)
                            .foregroundColor(.bondAccentTeal)
                    }
                }

                Spacer()

                // Active badge
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12))
                    Text("ACTIVE")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundColor(.bondAccentTeal)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.bondAccentTeal.opacity(0.2))
                .clipShape(Capsule())
            }
            .padding(20)

            // Divider
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.1), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)

            // Manage subscription button
            Button {
                haptic(.light)
                showingCustomerCenter = true
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Manage Subscription")
                            .font(.bondSubhead)
                            .foregroundColor(.white)

                        if let expirationDate = premiumManager.expirationDate {
                            Text(premiumManager.willRenew ? "Renews \(expirationDate.formatted(date: .abbreviated, time: .omitted))" : "Expires \(expirationDate.formatted(date: .abbreviated, time: .omitted))")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.bondTextMuted)
                }
                .padding(20)
            }
            .premiumButton()
        }
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(
                    LinearGradient(
                        colors: [.bondAccentTeal.opacity(0.6), .bondAccentPurple.opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
        .shadow(color: .bondAccentTeal.opacity(0.2), radius: 20, y: 10)
    }

    private var upgradeCard: some View {
        Button {
            haptic(.medium)
            showingSubscription = true
        } label: {
            VStack(spacing: 0) {
                // Premium header with logo
                HStack {
                    // Bond Pro Logo
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.bondCard)
                                .frame(width: 44, height: 44)

                            Image("bond_logo")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 28, height: 28)
                        }
                        .shadow(color: .bondAccentTeal.opacity(0.4), radius: 8)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("BOND PRO")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .tracking(2)
                                .foregroundColor(.white)

                            Text("Unlock everything")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextSecondary)
                        }
                    }

                    Spacer()

                    // Animated badge
                    Text("UPGRADE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            LinearGradient(
                                colors: [.bondAccentTeal, .bondAccentTeal.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                        .shadow(color: .bondAccentTeal.opacity(0.4), radius: 8)
                }
                .padding(20)

                // Divider
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, .white.opacity(0.1), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)

                // Features preview
                HStack(spacing: 16) {
                    featureChip(icon: "sparkles", text: "Smart")
                    featureChip(icon: "bell.badge.fill", text: "Reminders")
                    featureChip(icon: "icloud.fill", text: "Sync")

                    Spacer()

                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(20)
            }
            .background(
                ZStack {
                    // Animated gradient background
                    LinearGradient(
                        colors: [
                            Color.bondAccentPurple.opacity(0.25),
                            Color.bondAccentCoral.opacity(0.15),
                            Color.bondCard
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    // Shimmer overlay
                    if isAnimating {
                        shimmerOverlay
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.bondAccentPurple.opacity(0.6),
                                Color.bondAccentCoral.opacity(0.4),
                                Color.bondAccentTeal.opacity(0.3)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            )
            .shadow(color: .bondAccentPurple.opacity(0.2), radius: 20, y: 10)
        }
        .premiumButton()
    }

    private func featureChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundColor(.white.opacity(0.8))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.1))
        .clipShape(Capsule())
    }

    private var shimmerOverlay: some View {
        GeometryReader { geometry in
            LinearGradient(
                colors: [
                    .clear,
                    .white.opacity(0.05),
                    .white.opacity(0.1),
                    .white.opacity(0.05),
                    .clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(width: geometry.size.width * 2)
            .offset(x: -geometry.size.width)
            .animation(
                .linear(duration: 3).repeatForever(autoreverses: false),
                value: isAnimating
            )
        }
        .clipped()
    }

    // MARK: - Settings Sections
    private var settingsSections: some View {
        VStack(spacing: 20) {
            // Notifications
            settingsSection(title: "NOTIFICATIONS") {
                Toggle(isOn: $notificationsEnabled) {
                    HStack(spacing: 16) {
                        settingsIcon(icon: "bell.fill", color: .bondAccentTeal)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Notifications")
                                .font(.bondSubhead)
                                .foregroundColor(.white)
                            Text("Reminders for important dates")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                        }
                    }
                }
                .tint(.bondAccentTeal)
                .onChange(of: notificationsEnabled) { _, newValue in
                    Task {
                        if newValue {
                            let _ = await NotificationService.shared.requestAuthorization()
                        }
                    }
                }
            }

            // Privacy & Data
            settingsSection(title: "PRIVACY & DATA") {
                VStack(spacing: 0) {
                    // Privacy Policy
                    Button {
                        haptic(.light)
                        showingPrivacyPolicy = true
                    } label: {
                        HStack(spacing: 16) {
                            settingsIcon(icon: "hand.raised.fill", color: .bondAccentCoral)

                            Text("Privacy Policy")
                                .font(.bondSubhead)
                                .foregroundColor(.white)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.bondTextMuted)
                        }
                        .padding(.vertical, 4)
                    }
                    .premiumButton()

                    Divider()
                        .background(Color.bondBorder)
                        .padding(.leading, 72)

                    // Delete Account
                    Button {
                        haptic(.warning)
                        showingDeleteConfirmation = true
                    } label: {
                        HStack(spacing: 16) {
                            settingsIcon(icon: "trash.fill", color: .red)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Delete Account")
                                    .font(.bondSubhead)
                                    .foregroundColor(.red)

                                Text("Permanently delete all your data")
                                    .font(.bondMicro)
                                    .foregroundColor(.bondTextMuted)
                            }

                            Spacer()

                            if isDeleting {
                                ProgressView()
                                    .tint(.red)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .disabled(isDeleting)
                }
            }

            // Support
            settingsSection(title: "SUPPORT") {
                VStack(spacing: 0) {
                    Button {
                        haptic(.light)
                        requestAppReview()
                    } label: {
                        HStack(spacing: 16) {
                            settingsIcon(icon: "star.fill", color: .bondAccentTeal)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Rate Bond")
                                    .font(.bondSubhead)
                                    .foregroundColor(.white)

                                Text("Enjoying Bond? Leave a review")
                                    .font(.bondMicro)
                                    .foregroundColor(.bondTextMuted)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.bondTextMuted)
                        }
                        .padding(.vertical, 4)
                    }
                    .premiumButton()

                    Divider()
                        .background(Color.bondBorder)
                        .padding(.leading, 72)

                    Button {
                        haptic(.light)
                        if let url = URL(string: "https://docs.google.com/forms/d/e/1FAIpQLSeyWxUdpcCf6TwA3Og8dv5I8SsF_-hCzkxVGRN9mcSz1VS5ig/viewform?usp=dialog") {
                            openURL(url)
                        }
                    } label: {
                        HStack(spacing: 16) {
                            settingsIcon(icon: "envelope.fill", color: .bondAccentPurple)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Contact Us")
                                    .font(.bondSubhead)
                                    .foregroundColor(.white)

                                Text("Questions or feedback")
                                    .font(.bondMicro)
                                    .foregroundColor(.bondTextMuted)
                            }

                            Spacer()

                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.bondTextMuted)
                        }
                        .padding(.vertical, 4)
                    }
                    .premiumButton()
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)
                .padding(.horizontal, 8)

            content()
                .padding(16)
                .background(Color.bondCard)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.bondBorder, lineWidth: 1)
                )
        }
    }

    private func settingsIcon(icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 16))
            .foregroundColor(color)
            .frame(width: 40, height: 40)
            .background(color.opacity(0.15))
            .clipShape(Circle())
    }

    private func settingsRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String?,
        showChevron: Bool = false
    ) -> some View {
        Button {
            haptic(.light)
        } label: {
            HStack(spacing: 16) {
                settingsIcon(icon: icon, color: iconColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.bondSubhead)
                        .foregroundColor(.white)

                    if let subtitle {
                        Text(subtitle)
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }
                }

                Spacer()

                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.bondTextMuted)
                }
            }
            .padding(.vertical, 4)
        }
        .premiumButton()
    }

    // MARK: - App Info Section
    private var appInfoSection: some View {
        VStack(spacing: 24) {
            // Animated logo
            AnimatedBondLogo(size: 80)

            VStack(spacing: 8) {
                Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextSecondary)

                Text("Made with love for meaningful connections")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 40)
    }

    // MARK: - Helper Functions
    private func ensureProfileExists() {
        if profiles.isEmpty {
            let profile = UserProfile(name: "User")
            modelContext.insert(profile)
        }
    }

    private func requestAppReview() {
        // Try to get the current window scene for StoreKit review
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: windowScene)
        }
    }

    private func deleteAllData() {
        isDeleting = true

        Task {
            // Delete backend data first (Supabase feedback/error logs)
            await deleteBackendData()

            // Delete all local SwiftData
            await MainActor.run {
                do {
                    // Delete all People (cascades to memories, dates, etc.)
                    let peopleDescriptor = FetchDescriptor<Person>()
                    let people = try modelContext.fetch(peopleDescriptor)
                    for person in people {
                        modelContext.delete(person)
                    }

                    // Delete all UserProfiles
                    let profileDescriptor = FetchDescriptor<UserProfile>()
                    let allProfiles = try modelContext.fetch(profileDescriptor)
                    for profile in allProfiles {
                        modelContext.delete(profile)
                    }

                    // Delete any orphaned Memories
                    let memoryDescriptor = FetchDescriptor<Memory>()
                    let memories = try modelContext.fetch(memoryDescriptor)
                    for memory in memories {
                        modelContext.delete(memory)
                    }

                    // Delete any orphaned ImportantDates
                    let dateDescriptor = FetchDescriptor<ImportantDate>()
                    let dates = try modelContext.fetch(dateDescriptor)
                    for date in dates {
                        modelContext.delete(date)
                    }

                    // Delete any SavedSuggestions
                    let suggestionDescriptor = FetchDescriptor<SavedSuggestion>()
                    let suggestions = try modelContext.fetch(suggestionDescriptor)
                    for suggestion in suggestions {
                        modelContext.delete(suggestion)
                    }

                    // Delete any CustomReminders
                    let reminderDescriptor = FetchDescriptor<CustomReminder>()
                    let reminders = try modelContext.fetch(reminderDescriptor)
                    for reminder in reminders {
                        modelContext.delete(reminder)
                    }

                    // Save context
                    try modelContext.save()

                    // Clear UserDefaults
                    if let bundleId = Bundle.main.bundleIdentifier {
                        UserDefaults.standard.removePersistentDomain(forName: bundleId)
                    }

                    // Cancel all pending notifications
                    UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                    UNUserNotificationCenter.current().removeAllDeliveredNotifications()

                    isDeleting = false

                    // Exit the app after brief delay to show completion
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        exit(0)
                    }
                } catch {
                    print("Error deleting data: \(error)")
                    isDeleting = false
                }
            }
        }
    }

    private func deleteBackendData() async {
        // Call Supabase edge function to delete user's backend data
        let deviceId = UIDevice.current.identifierForVendor?.uuidString
        let deviceToken = await NotificationService.shared.deviceToken

        let url = URL(string: "https://vryxsnpnafuxftfxpwvw.supabase.co/functions/v1/delete-user-data")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: String] = [:]
        if let deviceId = deviceId {
            body["device_id"] = deviceId
        }
        if let deviceToken = deviceToken {
            body["device_token"] = deviceToken
        }

        request.httpBody = try? JSONEncoder().encode(body)

        do {
            let (_, _) = try await URLSession.shared.data(for: request)
            // Clear the device token from keychain after successful backend deletion
            await NotificationService.shared.clearDeviceToken()
        } catch {
            // Silent fail - local data will still be deleted
            print("Backend deletion failed: \(error)")
        }
    }

    private func exportUserData() {
        isExporting = true

        Task {
            do {
                // Fetch all data
                let peopleDescriptor = FetchDescriptor<Person>()
                let people = try modelContext.fetch(peopleDescriptor)

                let profileDescriptor = FetchDescriptor<UserProfile>()
                let allProfiles = try modelContext.fetch(profileDescriptor)

                // Build export data structure
                var exportData: [String: Any] = [
                    "exportDate": ISO8601DateFormatter().string(from: Date()),
                    "appVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
                ]

                // Export profile
                if let profile = allProfiles.first {
                    exportData["profile"] = [
                        "name": profile.name,
                        "dateOfBirth": profile.dateOfBirth.map { ISO8601DateFormatter().string(from: $0) },
                        "zodiacSign": profile.zodiacSign.rawValue,
                        "createdAt": ISO8601DateFormatter().string(from: profile.createdAt)
                    ]
                }

                // Export people with their memories and dates
                var peopleExport: [[String: Any]] = []
                for person in people {
                    var personData: [String: Any] = [
                        "name": person.name,
                        "relationshipType": person.relationshipType.rawValue,
                        "gender": person.gender?.rawValue,
                        "birthday": person.birthday.map { ISO8601DateFormatter().string(from: $0) },
                        "phoneNumber": person.phoneNumber,
                        "createdAt": ISO8601DateFormatter().string(from: person.createdAt)
                    ]

                    // Export memories
                    var memoriesExport: [[String: Any]] = []
                    for memory in person.memories {
                        memoriesExport.append([
                            "text": memory.text,
                            "type": memory.type.rawValue,
                            "tags": memory.tags,
                            "createdAt": ISO8601DateFormatter().string(from: memory.createdAt)
                        ])
                    }
                    personData["memories"] = memoriesExport

                    // Export important dates
                    var datesExport: [[String: Any]] = []
                    for date in person.importantDates {
                        datesExport.append([
                            "label": date.label ?? "",
                            "date": ISO8601DateFormatter().string(from: date.date),
                            "dateType": date.dateType.rawValue,
                            "createdAt": ISO8601DateFormatter().string(from: date.createdAt)
                        ])
                    }
                    personData["importantDates"] = datesExport

                    peopleExport.append(personData)
                }
                exportData["people"] = peopleExport

                // Convert to JSON
                let jsonData = try JSONSerialization.data(withJSONObject: exportData, options: [.prettyPrinted, .sortedKeys])

                // Save to temp file
                let fileName = "bond_export_\(Date().formatted(.dateTime.year().month().day())).json"
                let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
                try jsonData.write(to: tempURL)

                await MainActor.run {
                    exportURL = tempURL
                    isExporting = false
                    showingExportSheet = true
                }
            } catch {
                print("Export failed: \(error)")
                await MainActor.run {
                    isExporting = false
                }
            }
        }
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Subscription View (RevenueCat Integration)
struct SubscriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var premiumManager: PremiumManager
    @State private var selectedPackage: Package?
    @State private var isAnimating = false
    @State private var showingError = false

    var body: some View {
        ZStack {
            // Premium gradient background
            LinearGradient(
                colors: [
                    Color.bondBackground,
                    Color.bondAccentPurple.opacity(0.1),
                    Color.bondBackground
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Floating orbs
            floatingOrbs

            VStack(spacing: 0) {
                // Header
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
                    .premiumButton()

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        // Hero section with logo
                        heroSection
                            .scaleFadeIn(delay: 0.1)

                        // Features
                        featuresSection
                            .scaleFadeIn(delay: 0.15)

                        // Pricing from RevenueCat
                        pricingSection
                            .scaleFadeIn(delay: 0.2)

                        // CTA
                        ctaSection
                            .scaleFadeIn(delay: 0.25)

                        // Legal
                        legalSection
                            .scaleFadeIn(delay: 0.3)
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .task {
            await premiumManager.loadOfferings()
            // Select annual by default if available
            selectedPackage = premiumManager.annualPackage ?? premiumManager.monthlyPackage
        }
        .onAppear {
            withAnimation(.smoothSpring) {
                isAnimating = true
            }
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(premiumManager.purchaseError ?? "Something went wrong")
        }
    }

    private var floatingOrbs: some View {
        ZStack {
            Circle()
                .fill(Color.bondAccentPurple.opacity(0.2))
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: -50, y: -100)
                .floating(amount: 20, duration: 4)

            Circle()
                .fill(Color.bondAccentCoral.opacity(0.15))
                .frame(width: 250, height: 250)
                .blur(radius: 60)
                .offset(x: 100, y: 200)
                .floating(amount: 15, duration: 3)

            Circle()
                .fill(Color.bondAccentTeal.opacity(0.1))
                .frame(width: 200, height: 200)
                .blur(radius: 50)
                .offset(x: -80, y: 400)
                .floating(amount: 25, duration: 5)
        }
    }

    private var heroSection: some View {
        VStack(spacing: 24) {
            // Animated logo
            ZStack {
                // Glow rings
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [.bondAccentTeal.opacity(0.3), .bondAccentCoral.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                        .frame(width: 140 + CGFloat(index * 24), height: 140 + CGFloat(index * 24))
                        .opacity(isAnimating ? 0.5 : 0)
                        .scaleEffect(isAnimating ? 1 : 0.8)
                        .animation(
                            .easeInOut(duration: 2).repeatForever(autoreverses: true).delay(Double(index) * 0.3),
                            value: isAnimating
                        )
                }

                // Main logo circle with Bond logo
                Circle()
                    .fill(Color.bondCard)
                    .frame(width: 120, height: 120)
                    .shadow(color: .bondAccentTeal.opacity(0.4), radius: 20)
                    .overlay(
                        Image("bond_logo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 70, height: 70)
                    )
            }
            .padding(.top, 20)

            VStack(spacing: 12) {
                Text("Bond Pro")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("Get all you need to maintain\nmeaningful connections")
                    .font(.bondBody)
                    .foregroundColor(.bondTextSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var featuresSection: some View {
        VStack(spacing: 12) {
            ForEach(PremiumManager.premiumFeatures) { feature in
                premiumFeatureRow(feature: feature)
            }
        }
        .padding(.horizontal, 24)
    }

    private func premiumFeatureRow(feature: PremiumManager.PremiumFeature) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(feature.color.opacity(0.15))
                    .frame(width: 48, height: 48)

                Image(systemName: feature.icon)
                    .font(.system(size: 20))
                    .foregroundColor(feature.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(feature.title)
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text(feature.description)
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18))
                .foregroundColor(.bondAccentTeal)
        }
        .padding(14)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    private var pricingSection: some View {
        VStack(spacing: 12) {
            if premiumManager.isLoading && premiumManager.offerings == nil {
                // Loading state
                ProgressView()
                    .tint(.bondPrimary)
                    .frame(height: 150)
            } else if premiumManager.availablePackages.isEmpty {
                // No packages available
                Text("Unable to load pricing")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .frame(height: 150)
            } else {
                // Show packages from RevenueCat
                ForEach(premiumManager.availablePackages, id: \.identifier) { package in
                    packageCard(package)
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private func packageCard(_ package: Package) -> some View {
        let isSelected = selectedPackage?.identifier == package.identifier
        let isAnnual = package.packageType == .annual

        return Button {
            haptic(.selection)
            withAnimation(.smoothSpring) {
                selectedPackage = package
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        Text(packageTitle(for: package))
                            .font(.bondHeadline)
                            .foregroundColor(.white)

                        if isAnnual {
                            Text("BEST VALUE")
                                .font(.system(size: 9, weight: .black))
                                .foregroundColor(.black)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.bondAccentTeal, .bondAccentTeal.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .clipShape(Capsule())
                        }
                    }

                    if let introPrice = package.storeProduct.introductoryDiscount {
                        Text("Free trial: \(introPrice.subscriptionPeriod.debugDescription)")
                            .font(.bondCaption)
                            .foregroundColor(.bondAccentTeal)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(package.storeProduct.localizedPriceString)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text(periodLabel(for: package))
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }
            }
            .padding(20)
            .background(
                isSelected
                    ? LinearGradient(
                        colors: [Color.bondAccentPurple.opacity(0.2), Color.bondAccentCoral.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    : LinearGradient(colors: [Color.bondCard, Color.bondCard], startPoint: .top, endPoint: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        isSelected
                            ? LinearGradient(
                                colors: [.bondAccentPurple, .bondAccentCoral],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            : LinearGradient(colors: [Color.bondBorder, Color.bondBorder], startPoint: .top, endPoint: .bottom),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .premiumButton()
    }

    private func packageTitle(for package: Package) -> String {
        switch package.packageType {
        case .monthly:
            return "Monthly"
        case .annual:
            return "Annual"
        case .lifetime:
            return "Lifetime"
        default:
            return package.storeProduct.localizedTitle
        }
    }

    private func periodLabel(for package: Package) -> String {
        switch package.packageType {
        case .monthly:
            return "/month"
        case .annual:
            return "/year"
        case .lifetime:
            return "one-time"
        default:
            return ""
        }
    }

    private var ctaSection: some View {
        VStack(spacing: 16) {
            Button {
                Task {
                    guard let package = selectedPackage else { return }
                    do {
                        try await premiumManager.purchase(package: package)
                        dismiss()
                    } catch {
                        showingError = true
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    if premiumManager.isLoading {
                        ProgressView()
                            .tint(.black)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 18))

                        Text(ctaButtonText)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(
                    LinearGradient(
                        colors: [.white, .white.opacity(0.95)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 30))
                .shadow(color: .white.opacity(0.3), radius: 20)
            }
            .disabled(selectedPackage == nil || premiumManager.isLoading)
            .opacity(selectedPackage == nil ? 0.5 : 1)
            .premiumButton()

            if let package = selectedPackage,
               package.storeProduct.introductoryDiscount != nil {
                Text("Free trial included, cancel anytime")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }
        }
        .padding(.horizontal, 24)
    }

    private var ctaButtonText: String {
        guard let package = selectedPackage else {
            return "Select a Plan"
        }

        if package.storeProduct.introductoryDiscount != nil {
            return "Start Free Trial"
        } else {
            return "Subscribe Now"
        }
    }

    private var legalSection: some View {
        VStack(spacing: 12) {
            Button {
                Task {
                    do {
                        try await premiumManager.restorePurchases()
                        if premiumManager.isPremium {
                            dismiss()
                        }
                    } catch {
                        showingError = true
                    }
                }
            } label: {
                if premiumManager.isLoading {
                    ProgressView()
                        .tint(.bondTextSecondary)
                } else {
                    Text("Restore Purchases")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextSecondary)
                }
            }

            HStack(spacing: 24) {
                Link("Terms", destination: URL(string: "https://getbond.app/terms")!)
                Link("Privacy", destination: URL(string: "https://getbond.app/privacy")!)
            }
            .font(.bondCaption)
            .foregroundColor(.bondTextMuted)

            Text("Subscriptions automatically renew unless cancelled at least 24 hours before the end of the current period.")
                .font(.system(size: 10))
                .foregroundColor(.bondTextMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.bottom, 20)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [UserProfile.self], inMemory: true)
        .environmentObject(PremiumManager.shared)
}

#Preview("Subscription") {
    SubscriptionView()
        .environmentObject(PremiumManager.shared)
}
