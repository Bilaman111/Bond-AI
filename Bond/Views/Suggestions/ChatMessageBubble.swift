//
//  ChatMessageBubble.swift
//  Bond
//
//  Message bubble components for AI chat interface
//

import SwiftUI

// MARK: - User Message Bubble

struct UserMessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            Spacer(minLength: 60)

            Text(message.content)
                .font(.bondBody)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.bondAccentTeal)
                .clipShape(ChatBubbleShape(isFromUser: true))
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - AI Message Bubble

struct AIMessageBubble: View {
    let message: ChatMessage
    let category: SuggestionCategory
    let onCopySuggestion: ((String) -> Void)?

    init(
        message: ChatMessage,
        category: SuggestionCategory,
        onCopySuggestion: ((String) -> Void)? = nil
    ) {
        self.message = message
        self.category = category
        self.onCopySuggestion = onCopySuggestion
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // AI Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [category.cardBackgroundColor, category.cardBackgroundColor.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)

                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 12) {
                // Message content
                Text(message.content)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.bondCard)
                    .clipShape(ChatBubbleShape(isFromUser: false))

                // Suggestions if present
                if let suggestions = message.suggestions, !suggestions.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(suggestions, id: \.self) { suggestion in
                            SuggestionBubble(
                                suggestion: suggestion,
                                category: category,
                                onCopy: { onCopySuggestion?(suggestion) }
                            )
                        }
                    }
                }
            }

            Spacer(minLength: 40)
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Suggestion Bubble

struct SuggestionBubble: View {
    let suggestion: String
    let category: SuggestionCategory
    let onCopy: () -> Void

    @State private var showCopied = false

    var body: some View {
        Button {
            haptic(.medium)
            UIPasteboard.general.string = suggestion
            showCopied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                showCopied = false
            }
            onCopy()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 14))
                    .foregroundColor(category.cardBackgroundColor)

                Text(suggestion)
                    .font(.bondCaption)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: showCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 12))
                    .foregroundColor(showCopied ? .green : .bondTextMuted)
            }
            .padding(12)
            .background(category.cardBackgroundColor.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(category.cardBackgroundColor.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Chat Typing Indicator

struct ChatTypingIndicator: View {
    let category: SuggestionCategory

    @State private var animationOffset: CGFloat = 0

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // AI Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [category.cardBackgroundColor, category.cardBackgroundColor.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)

                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
            }

            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.bondTextMuted)
                        .frame(width: 8, height: 8)
                        .offset(y: animationOffset(for: index))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.bondCard)
            .clipShape(ChatBubbleShape(isFromUser: false))

            Spacer()
        }
        .padding(.horizontal, 16)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                animationOffset = -6
            }
        }
    }

    private func animationOffset(for index: Int) -> CGFloat {
        let delay = Double(index) * 0.15
        return animationOffset * cos(delay * .pi)
    }
}

// MARK: - Chat Bubble Shape

struct ChatBubbleShape: Shape {
    let isFromUser: Bool

    func path(in rect: CGRect) -> Path {
        let radius: CGFloat = 20
        let smallRadius: CGFloat = 4

        var path = Path()

        if isFromUser {
            // User bubble: rounded except bottom-right
            path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
            path.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.minY + radius),
                       radius: radius,
                       startAngle: .degrees(-90),
                       endAngle: .degrees(0),
                       clockwise: false)
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - smallRadius))
            path.addArc(center: CGPoint(x: rect.maxX - smallRadius, y: rect.maxY - smallRadius),
                       radius: smallRadius,
                       startAngle: .degrees(0),
                       endAngle: .degrees(90),
                       clockwise: false)
            path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
            path.addArc(center: CGPoint(x: rect.minX + radius, y: rect.maxY - radius),
                       radius: radius,
                       startAngle: .degrees(90),
                       endAngle: .degrees(180),
                       clockwise: false)
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
            path.addArc(center: CGPoint(x: rect.minX + radius, y: rect.minY + radius),
                       radius: radius,
                       startAngle: .degrees(180),
                       endAngle: .degrees(270),
                       clockwise: false)
        } else {
            // AI bubble: rounded except bottom-left
            path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
            path.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.minY + radius),
                       radius: radius,
                       startAngle: .degrees(-90),
                       endAngle: .degrees(0),
                       clockwise: false)
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
            path.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.maxY - radius),
                       radius: radius,
                       startAngle: .degrees(0),
                       endAngle: .degrees(90),
                       clockwise: false)
            path.addLine(to: CGPoint(x: rect.minX + smallRadius, y: rect.maxY))
            path.addArc(center: CGPoint(x: rect.minX + smallRadius, y: rect.maxY - smallRadius),
                       radius: smallRadius,
                       startAngle: .degrees(90),
                       endAngle: .degrees(180),
                       clockwise: false)
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
            path.addArc(center: CGPoint(x: rect.minX + radius, y: rect.minY + radius),
                       radius: radius,
                       startAngle: .degrees(180),
                       endAngle: .degrees(270),
                       clockwise: false)
        }

        return path
    }
}

// MARK: - Previews

#Preview("User Message") {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        UserMessageBubble(message: .user("Something romantic for our anniversary"))
    }
}

#Preview("AI Message") {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        AIMessageBubble(
            message: ChatMessage(
                role: .assistant,
                content: "Here are some romantic date ideas for your anniversary:",
                suggestions: [
                    "Rooftop dinner at a fancy restaurant with city views",
                    "Sunset picnic at the beach with wine and cheese",
                    "Private cooking class together"
                ]
            ),
            category: .date
        )
    }
}

#Preview("Typing Indicator") {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        ChatTypingIndicator(category: .text)
    }
}
