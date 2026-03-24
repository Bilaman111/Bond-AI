//
//  OverviewTabView.swift
//  Bond
//
//  Simplified overview with "one insight + one action" philosophy
//

import SwiftUI

struct OverviewTabView: View {
    let person: Person
    let onAddMemory: () -> Void
    let onAddDate: () -> Void
    let onEditMemory: (Memory) -> Void
    let onOpenSuggestions: (SuggestionCategory) -> Void
    let onGoToDetails: () -> Void

    // MARK: - Insight Priority Logic
    private enum InsightType {
        case upcomingDate(ImportantDate)
        case addDatePrompt
    }

    private var primaryInsight: InsightType {
        // Priority 1 & 2: Show upcoming date (within or beyond 30 days)
        if let upcomingDate = person.upcomingDate {
            return .upcomingDate(upcomingDate)
        }
        // Priority 3: No dates - prompt to add
        return .addDatePrompt
    }

    // Get key memory highlights (max 2)
    private var keyMemories: [Memory] {
        var result: [Memory] = []

        // Find first preference
        if let preference = person.memories.first(where: { $0.type == .preference }) {
            result.append(preference)
        }

        // Find first note (different from preference)
        if let note = person.memories.first(where: { $0.type == .note }) {
            result.append(note)
        }

        // If still room, add any other memory type
        if result.count < 2 {
            for memory in person.memories where !result.contains(where: { $0.id == memory.id }) {
                result.append(memory)
                if result.count >= 2 { break }
            }
        }

        return result
    }

    var body: some View {
        VStack(spacing: 16) {
            // Primary Insight Card
            primaryInsightCard

            // AI Suggestions Row
            aiActionsRow

            // Key Memory Highlights (max 2)
            VStack(alignment: .leading, spacing: 12) {
                Text("MORE DETAILS MAKE BETTER SUGGESTIONS")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
                    .textCase(.uppercase)
                    .tracking(1.5)

                if keyMemories.isEmpty {
                    emptyMemoriesPrompt
                } else {
                    keyMemoriesGrid
                }
            }

            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: - Primary Insight Card
    @ViewBuilder
    private var primaryInsightCard: some View {
        switch primaryInsight {
        case .upcomingDate(let date):
            upcomingDateCard(for: date)
        case .addDatePrompt:
            addDatePromptCard
        }
    }

    private func upcomingDateCard(for date: ImportantDate) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Text("UPCOMING")
                    .font(.bondMicro)
                    .fontWeight(.bold)
                    .tracking(1.5)
                    .foregroundColor(date.dateType.color)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(date.dateType.color.opacity(0.15))
                    .clipShape(Capsule())

                Spacer()

                Image(systemName: date.dateType.icon)
                    .font(.system(size: 24))
                    .foregroundColor(date.dateType.color)
            }

            // Title and subtitle
            VStack(alignment: .leading, spacing: 4) {
                Text(date.displayTitle)
                    .font(.bondTitle1)
                    .foregroundColor(.white)

                if let days = date.daysUntil {
                    Text(days == 0 ? "Today" : "In \(days) days")
                        .font(.bondHeadline)
                        .foregroundColor(.bondTextSecondary)
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(date.dateType.color.opacity(0.3), lineWidth: 1)
        )
    }

    private var addDatePromptCard: some View {
        Button {
            onAddDate()
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "calendar.badge.plus")
                    .font(.system(size: 32))
                    .foregroundColor(.bondAccentTeal)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Add an anniversary or special date")
                        .font(.bondHeadline)
                        .foregroundColor(.white)

                    Text("Track milestones that matter")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.bondTextMuted)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
        .premiumButton()
    }

    // MARK: - AI Actions Row
    private var aiActionsRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("GET SUGGESTIONS")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            HStack(spacing: 12) {
                AIActionCard(
                    icon: "message.fill",
                    title: "Get a reply",
                    category: .text,
                    onTap: {
                        onOpenSuggestions(.text)
                    }
                )
                AIActionCard(
                    icon: "gift.fill",
                    title: "Gift ideas",
                    category: .gift,
                    onTap: {
                        onOpenSuggestions(.gift)
                    }
                )
                AIActionCard(
                    icon: "cup.and.saucer.fill",
                    title: "Date ideas",
                    category: .date,
                    onTap: {
                        onOpenSuggestions(.date)
                    }
                )
            }
        }
    }

    // MARK: - Key Memories Grid
    private var keyMemoriesGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(keyMemories) { memory in
                Button {
                    haptic(.light)
                    onEditMemory(memory)
                } label: {
                    KeyMemoryCard(memory: memory)
                }
                .buttonStyle(PlainButtonStyle())
                .premiumButton(scale: 0.97)
            }
        }
    }

    // MARK: - Empty Memories Prompt
    private var emptyMemoriesPrompt: some View {
        Button {
            onAddMemory()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.bondAccentTeal)

                Text("Add details to unlock personalized suggestions")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)

                Spacer()
            }
            .padding(16)
            .background(Color.white.opacity(0.03))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.bondBorder, style: StrokeStyle(lineWidth: 1, dash: [6]))
            )
        }
    }
}

// MARK: - Key Memory Card
struct KeyMemoryCard: View {
    let memory: Memory

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Type indicator
            HStack {
                Image(systemName: memory.type.icon)
                    .font(.system(size: 14))
                    .foregroundColor(memory.type.color)

                Text(memory.type.displayName)
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
                    .textCase(.uppercase)
                    .tracking(0.5)
            }

            // Memory text
            Text(memory.text)
                .font(.bondCaption)
                .foregroundColor(.white)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

#Preview {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        OverviewTabView(
            person: Person.preview,
            onAddMemory: {},
            onAddDate: {},
            onEditMemory: { _ in },
            onOpenSuggestions: { _ in },
            onGoToDetails: {}
        )
    }
}
