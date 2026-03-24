//
//  ContactUsView.swift
//  Bond
//
//  Contact form for questions and feedback
//

import SwiftUI
import MessageUI

struct ContactUsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var selectedTopic: ContactTopic = .feedback
    @State private var message = ""
    @State private var email = ""
    @State private var isSending = false
    @State private var showingSuccess = false
    @State private var showingError = false
    @State private var errorMessage = ""

    enum ContactTopic: String, CaseIterable {
        case feedback = "General Feedback"
        case bug = "Report a Bug"
        case feature = "Feature Request"
        case subscription = "Subscription Help"
        case other = "Other"

        var icon: String {
            switch self {
            case .feedback: return "heart.fill"
            case .bug: return "ladybug.fill"
            case .feature: return "lightbulb.fill"
            case .subscription: return "creditcard.fill"
            case .other: return "questionmark.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .feedback: return .bondAccentCoral
            case .bug: return .red
            case .feature: return .bondAccentTeal
            case .subscription: return .bondAccentPurple
            case .other: return .bondTextSecondary
            }
        }
    }

    private var canSend: Bool {
        !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        message.count >= 10
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        headerSection

                        // Topic selector
                        topicSection

                        // Email field (optional)
                        emailSection

                        // Message field
                        messageSection

                        // Send button
                        sendButton

                        // Alternative contact
                        alternativeContact
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("Contact Us")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.bondTextSecondary)
                }
            }
            .alert("Message Sent!", isPresented: $showingSuccess) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Thank you for your feedback. We'll get back to you soon!")
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.bondAccentPurple.opacity(0.3), .bondAccentTeal.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)

                Image(systemName: "envelope.open.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.bondAccentTeal)
            }

            Text("We'd love to hear from you!")
                .font(.bondHeadline)
                .foregroundColor(.white)

            Text("Questions, feedback, or feature requests?")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 16)
    }

    // MARK: - Topic Section
    private var topicSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TOPIC")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ContactTopic.allCases, id: \.self) { topic in
                        topicChip(topic)
                    }
                }
            }
        }
    }

    private func topicChip(_ topic: ContactTopic) -> some View {
        Button {
            haptic(.selection)
            withAnimation(.smoothSpring) {
                selectedTopic = topic
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: topic.icon)
                    .font(.system(size: 12))

                Text(topic.rawValue)
                    .font(.bondCaption)
                    .fontWeight(.medium)
            }
            .foregroundColor(selectedTopic == topic ? .black : topic.color)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                selectedTopic == topic
                    ? Color.white
                    : topic.color.opacity(0.15)
            )
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(
                        selectedTopic == topic ? Color.clear : topic.color.opacity(0.3),
                        lineWidth: 1
                    )
            )
        }
        .premiumButton(scale: 0.97)
    }

    // MARK: - Email Section
    private var emailSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("YOUR EMAIL")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
                    .textCase(.uppercase)
                    .tracking(1.5)

                Text("(Optional)")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted.opacity(0.6))
            }

            TextField("email@example.com", text: $email)
                .font(.bondBody)
                .foregroundColor(.white)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .autocapitalization(.none)
                .padding(16)
                .background(Color.bondInput)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.bondBorder, lineWidth: 1)
                )

            Text("So we can respond to you")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
        }
    }

    // MARK: - Message Section
    private var messageSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MESSAGE")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            ZStack(alignment: .topLeading) {
                if message.isEmpty {
                    Text("Tell us what's on your mind...")
                        .font(.bondBody)
                        .foregroundColor(.bondTextMuted)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                }

                TextEditor(text: $message)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }
            .frame(minHeight: 150)
            .background(Color.bondInput)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )

            HStack {
                Text("\(message.count) characters")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)

                Spacer()

                if message.count < 10 && !message.isEmpty {
                    Text("Minimum 10 characters")
                        .font(.bondMicro)
                        .foregroundColor(.bondAccentCoral)
                }
            }
        }
    }

    // MARK: - Send Button
    private var sendButton: some View {
        Button {
            sendFeedback()
        } label: {
            HStack(spacing: 10) {
                if isSending {
                    ProgressView()
                        .tint(.black)
                } else {
                    Image(systemName: "paperplane.fill")
                }

                Text(isSending ? "Sending..." : "Send Message")
                    .font(.bondSubhead)
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                canSend
                    ? Color.white
                    : Color.white.opacity(0.3)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .disabled(!canSend || isSending)
        .premiumButton()
    }

    // MARK: - Alternative Contact
    private var alternativeContact: some View {
        VStack(spacing: 16) {
            Text("Or reach us directly:")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)

            HStack(spacing: 24) {
                // Email button
                Button {
                    openEmailClient()
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: "envelope.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.bondAccentTeal)
                            .frame(width: 48, height: 48)
                            .background(Color.bondCard)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(Color.bondBorder, lineWidth: 1)
                            )

                        Text("Email")
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }
                }
                .premiumButton()

                // Twitter/X button
                Button {
                    if let url = URL(string: "https://twitter.com/bondapp") {
                        openURL(url)
                    }
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: "at")
                            .font(.system(size: 20))
                            .foregroundColor(.bondAccentPurple)
                            .frame(width: 48, height: 48)
                            .background(Color.bondCard)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(Color.bondBorder, lineWidth: 1)
                            )

                        Text("Twitter")
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }
                }
                .premiumButton()
            }
        }
        .padding(.top, 16)
    }

    // MARK: - Actions
    private func sendFeedback() {
        guard canSend else { return }

        isSending = true
        haptic(.light)

        Task {
            do {
                let _ = try await FeedbackService.shared.sendFeedback(
                    topic: selectedTopic.rawValue,
                    message: message,
                    email: email.isEmpty ? nil : email
                )

                await MainActor.run {
                    isSending = false
                    haptic(.success)
                    showingSuccess = true
                }
            } catch let error as FeedbackError {
                await MainActor.run {
                    isSending = false
                    haptic(.error)
                    errorMessage = error.localizedDescription
                    showingError = true
                }
            } catch {
                await MainActor.run {
                    isSending = false
                    haptic(.error)
                    errorMessage = "Something went wrong. Please try again."
                    showingError = true
                }
            }
        }
    }

    private func openEmailClient() {
        let subject = "[\(selectedTopic.rawValue)] Bond App Feedback"
        let body = message.isEmpty ? "" : message

        let emailString = "mailto:support@bondapp.io?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&body=\(body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"

        if let url = URL(string: emailString) {
            openURL(url)
        }
    }
}

#Preview {
    ContactUsView()
}
