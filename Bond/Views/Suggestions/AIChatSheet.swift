//
//  AIChatSheet.swift
//  Bond
//
//  Conversational AI chat interface for personalized suggestions
//

import SwiftUI

struct AIChatSheet: View {
    let person: Person
    let category: SuggestionCategory
    @Binding var isPresented: Bool

    private var suggestionService: SuggestionService { SuggestionService.shared }
    private var locationService: LocationService { LocationService.shared }

    @State private var messages: [ChatMessage] = []
    @State private var inputText: String = ""
    @State private var isLoading: Bool = false
    @FocusState private var isInputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            Divider()
                .background(Color.bondBorder)

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(messages) { message in
                            if message.role == .user {
                                UserMessageBubble(message: message)
                            } else {
                                AIMessageBubble(
                                    message: message,
                                    category: category,
                                    onCopySuggestion: { _ in
                                        haptic(.success)
                                    }
                                )
                            }
                        }

                        if isLoading {
                            ChatTypingIndicator(category: category)
                        }
                    }
                    .padding(.vertical, 16)
                }
                .onChange(of: messages.count) { _, _ in
                    if let lastMessage = messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: isLoading) { _, loading in
                    if loading {
                        withAnimation {
                            proxy.scrollTo("typing", anchor: .bottom)
                        }
                    }
                }
            }

            // Input area
            inputArea
        }
        .background(Color.bondBackground)
        .onAppear {
            // Track AI chat opened
            AnalyticsService.shared.track(.aiChatOpened, properties: [
                "category": category.rawValue
            ])

            // Add initial AI prompt
            messages.append(.initialPrompt(for: category, personName: person.name))
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Button {
                haptic(.light)
                isPresented = false
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.bondTextSecondary)
                    .frame(width: 32, height: 32)
                    .background(Color.bondCard)
                    .clipShape(Circle())
            }

            Spacer()

            Text(category.displayName)
                .font(.bondHeadline)
                .foregroundColor(.white)

            Spacer()

            // Invisible spacer for balance
            Color.clear
                .frame(width: 32, height: 32)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    // MARK: - Input Area

    private var inputArea: some View {
        VStack(spacing: 0) {
            Divider()
                .background(Color.bondBorder)

            HStack(spacing: 12) {
                // Text field
                TextField("Type your message...", text: $inputText, axis: .vertical)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .lineLimit(1...4)
                    .focused($isInputFocused)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.bondCard)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(isInputFocused ? Color.bondAccentTeal : Color.bondBorder, lineWidth: 1)
                    )

                // Send button
                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(
                            inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color.bondCard
                                : Color.bondAccentTeal
                        )
                        .clipShape(Circle())
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.bondBackground)
        }
    }

    // MARK: - Actions

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        haptic(.light)

        // Track message sent
        AnalyticsService.shared.track(.aiChatMessageSent, properties: [
            "category": category.rawValue,
            "message_count": messages.filter { $0.role == .user }.count + 1
        ])

        // Add user message
        let userMessage = ChatMessage.user(text)
        messages.append(userMessage)
        inputText = ""
        isInputFocused = false

        // Generate AI response
        Task {
            await generateResponse(for: text)
        }
    }

    private func generateResponse(for userInput: String) async {
        isLoading = true

        do {
            // Build conversation context
            let conversationContext = messages.map { message in
                "\(message.role == .user ? "User" : "Assistant"): \(message.content)"
            }.joined(separator: "\n")

            // Include location for date suggestions
            let location: String? = category == .date ? locationService.effectiveCity : nil

            // Call API for conversational response
            let response = try await suggestionService.generateConversationalSuggestions(
                for: person,
                category: category,
                conversation: conversationContext,
                userMessage: userInput,
                location: location
            )

            isLoading = false

            // Add AI response
            let aiMessage = ChatMessage(
                role: .assistant,
                content: response.message,
                suggestions: response.suggestions
            )
            messages.append(aiMessage)

        } catch {
            isLoading = false

            // Add error message
            let errorMessage = ChatMessage.assistant(
                "I'm having trouble connecting right now. Please try again in a moment."
            )
            messages.append(errorMessage)
        }
    }
}

// MARK: - Preview

#Preview {
    AIChatSheet(
        person: Person.preview,
        category: .date,
        isPresented: .constant(true)
    )
}
