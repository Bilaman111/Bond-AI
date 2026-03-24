//
//  AIActionCard.swift
//  Bond
//
//  Quick action card for AI suggestions
//

import SwiftUI

struct AIActionCard: View {
    let icon: String
    let title: String
    let category: SuggestionCategory
    let onTap: () -> Void

    @AppStorage("hasUsedAISuggestions") private var hasUsedAISuggestions = false

    var body: some View {
        Button {
            haptic(.medium)
            onTap()
        } label: {
            VStack(spacing: 10) {
                // Icon with subtle glow
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)

                Text(title)
                    .font(.bondCaption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(
                LinearGradient(
                    colors: [
                        category.cardBackgroundColor,
                        category.cardBackgroundColor.opacity(0.7)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: category.cardBackgroundColor.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .premiumButton(scale: 0.95)
        .pulse(scale: hasUsedAISuggestions ? 1.0 : 1.02, duration: 2.5)
    }
}

#Preview {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        HStack(spacing: 12) {
            AIActionCard(
                icon: "message.fill",
                title: "Get a reply",
                category: .text,
                onTap: {}
            )
            AIActionCard(
                icon: "gift.fill",
                title: "Gift ideas",
                category: .gift,
                onTap: {}
            )
            AIActionCard(
                icon: "cup.and.saucer.fill",
                title: "Date ideas",
                category: .date,
                onTap: {}
            )
        }
        .padding(.horizontal, 24)
    }
}
