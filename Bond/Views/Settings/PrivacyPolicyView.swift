//
//  PrivacyPolicyView.swift
//  Bond
//
//  Privacy Policy display
//

import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Last updated
                        Text("Last updated: December 2024")
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)

                        // Introduction
                        policySection(
                            title: "Introduction",
                            content: """
                            Bond ("we", "our", or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, and safeguard your information when you use our mobile application.

                            By using Bond, you agree to the collection and use of information in accordance with this policy.
                            """
                        )

                        // Data Collection
                        policySection(
                            title: "Information We Collect",
                            content: """
                            Bond collects and stores the following information locally on your device:

                            - Profile Information: Your name, birthday, and profile photo
                            - People Data: Names, birthdays, relationship types, and details about people you add
                            - Memories: Personal details, memories, and preferences you save
                            - Important Dates: Dates and events you want to remember
                            - App Preferences: Your notification and display preferences

                            This data is stored securely on your device and is not transmitted to our servers unless you explicitly enable cloud sync.
                            """
                        )

                        // AI Features
                        policySection(
                            title: "AI-Powered Features",
                            content: """
                            When you use AI-powered features like suggestions or chat assist:

                            - Context about your relationships (names, relationship types, notes) is sent to our secure servers
                            - This data is processed by AI to generate personalized suggestions
                            - We do not store conversation data or AI requests longer than necessary to provide the service
                            - AI-generated content is returned to your device and stored locally
                            """
                        )

                        // Data Storage
                        policySection(
                            title: "Data Storage & Security",
                            content: """
                            - All personal data is stored locally on your device using Apple's secure SwiftData framework
                            - If you enable iCloud sync, your data is encrypted and stored in your personal iCloud account
                            - We use industry-standard encryption for any data transmitted to our servers
                            - We do not sell, trade, or rent your personal information to third parties
                            """
                        )

                        // Third Party
                        policySection(
                            title: "Third-Party Services",
                            content: """
                            Bond may use the following third-party services:

                            - OpenAI: For AI-powered suggestions (data is processed according to OpenAI's privacy policy)
                            - Apple Services: For notifications, iCloud sync, and in-app purchases
                            - Analytics: Anonymous usage data to improve the app (no personal information)
                            """
                        )

                        // Your Rights
                        policySection(
                            title: "Your Rights",
                            content: """
                            You have the right to:

                            - Access all data stored about you in the app
                            - Delete your data at any time by uninstalling the app
                            - Export your data (coming soon)
                            - Opt out of AI features while still using the app
                            - Disable notifications at any time
                            """
                        )

                        // Children
                        policySection(
                            title: "Children's Privacy",
                            content: """
                            Bond is not intended for use by children under 13 years of age. We do not knowingly collect personal information from children under 13.
                            """
                        )

                        // Changes
                        policySection(
                            title: "Changes to This Policy",
                            content: """
                            We may update our Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy in the app and updating the "Last updated" date.
                            """
                        )

                        // Contact
                        policySection(
                            title: "Contact Us",
                            content: """
                            If you have any questions about this Privacy Policy, please contact us at:

                            Email: privacy@bondapp.io
                            """
                        )

                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                }
            }
            .navigationTitle("Privacy Policy")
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

    private func policySection(title: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.bondHeadline)
                .foregroundColor(.white)

            Text(content)
                .font(.bondBody)
                .foregroundColor(.bondTextSecondary)
                .lineSpacing(4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

#Preview {
    PrivacyPolicyView()
}
