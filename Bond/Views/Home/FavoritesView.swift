//
//  FavoritesView.swift
//  Bond
//
//  Saved suggestions - texts, dates, gifts that worked well
//

import SwiftUI
import SwiftData

struct FavoritesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedSuggestion.savedAt, order: .reverse) private var savedSuggestions: [SavedSuggestion]

    @State private var selectedFilter: SuggestionCategory? = nil
    @State private var suggestionToDelete: SavedSuggestion?
    @State private var showingDeleteConfirmation = false
    @State private var showingAddFavorite = false

    private var filteredSuggestions: [SavedSuggestion] {
        if let filter = selectedFilter {
            return savedSuggestions.filter { $0.category == filter }
        }
        return savedSuggestions
    }

    // Filter categories for favorites (only the main 3)
    private let filterCategories: [SuggestionCategory] = [.text, .date, .gift]

    var body: some View {
        GeometryReader { geometry in
            let isIPad = geometry.size.width > 600
            let maxContentWidth: CGFloat = isIPad ? 600 : .infinity

            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Header with logo
                        headerView

                        // Filter chips
                        filterChipsView

                        // Content
                        if savedSuggestions.isEmpty {
                            emptyState
                        } else if filteredSuggestions.isEmpty {
                            noResultsState
                        } else {
                            suggestionsListView
                        }
                    }
                    .frame(maxWidth: maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 120)
                }
            }
        }
        .confirmationDialog(
            "Remove from favorites?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                if let suggestion = suggestionToDelete {
                    withAnimation(.smoothSpring) {
                        modelContext.delete(suggestion)
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showingAddFavorite) {
            AddFavoriteView()
        }
    }

    // MARK: - Header
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Favorites")
                    .font(.bondTitle1)
                    .foregroundColor(.white)

                Text("Suggestions worth keeping.")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }

            Spacer()

            // Count badge
            if !savedSuggestions.isEmpty {
                Text("\(savedSuggestions.count)")
                    .font(.bondCaption)
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                    .frame(width: 32, height: 32)
                    .background(Color.white)
                    .clipShape(Circle())
            }

            // Add button
            Button {
                haptic(.light)
                showingAddFavorite = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.black)
                    .frame(width: 44, height: 44)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            .premiumButton()
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: - Filter Chips
    private var filterChipsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // All filter
                filterChip(
                    title: "All",
                    icon: "star.fill",
                    isSelected: selectedFilter == nil,
                    color: .white
                ) {
                    selectedFilter = nil
                }

                // Category filters
                ForEach(filterCategories, id: \.self) { category in
                    filterChip(
                        title: category.filterName,
                        icon: category.icon,
                        isSelected: selectedFilter == category,
                        color: category.color
                    ) {
                        selectedFilter = category
                    }
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private func filterChip(title: String, icon: String, isSelected: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button {
            haptic(.selection)
            withAnimation(.smoothSpring) {
                action()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))

                Text(title)
                    .font(.bondCaption)
                    .fontWeight(.semibold)
            }
            .foregroundColor(isSelected ? .black : .bondTextSecondary)
            .padding(.horizontal, 16)
            .frame(height: 38)
            .background(
                Capsule()
                    .fill(isSelected ? Color.white : Color.bondCard)
                    .shadow(color: isSelected ? color.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : Color.bondBorderLight, lineWidth: 1)
            )
        }
        .premiumButton(scale: 0.95)
    }

    // MARK: - Suggestions List
    private var suggestionsListView: some View {
        VStack(spacing: 12) {
            ForEach(Array(filteredSuggestions.enumerated()), id: \.element.id) { index, suggestion in
                SavedSuggestionCard(
                    suggestion: suggestion,
                    onCopy: {
                        UIPasteboard.general.string = suggestion.text
                        haptic(.success)
                    },
                    onDelete: {
                        suggestionToDelete = suggestion
                        showingDeleteConfirmation = true
                    }
                )
                .scaleFadeIn(delay: Double(index) * 0.03, scale: 0.95)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.bondAccentTeal.opacity(0.2), Color.bondAccentCoral.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)

                Image(systemName: "star.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.bondAccentTeal.opacity(0.6))
            }

            VStack(spacing: 8) {
                Text("No favorites yet")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text("Tap the star on any suggestion to save it here")
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    // MARK: - No Results State
    private var noResultsState: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundColor(.bondTextMuted)

            Text("No \(selectedFilter?.displayName.lowercased() ?? "suggestions") saved")
                .font(.bondBody)
                .foregroundColor(.bondTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }
}

// MARK: - Saved Suggestion Card
struct SavedSuggestionCard: View {
    let suggestion: SavedSuggestion
    let onCopy: () -> Void
    let onDelete: () -> Void

    @State private var showCopiedFeedback = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with category and actions
            HStack {
                // Category badge
                HStack(spacing: 6) {
                    Image(systemName: suggestion.category.icon)
                        .font(.system(size: 12, weight: .semibold))

                    Text(suggestion.category.displayName)
                        .font(.bondMicro)
                        .textCase(.uppercase)
                        .tracking(1)
                }
                .foregroundColor(suggestion.category.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(suggestion.category.color.opacity(0.15))
                .clipShape(Capsule())

                Spacer()

                // Person name if available
                if let personName = suggestion.personName {
                    Text("for \(personName)")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }
            }

            // Suggestion text
            Text(suggestion.text)
                .font(.bondBody)
                .foregroundColor(.white)
                .lineLimit(5)

            // Actions
            HStack(spacing: 12) {
                // Copy button
                Button {
                    onCopy()
                    showCopiedFeedback = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        showCopiedFeedback = false
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showCopiedFeedback ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 14))

                        Text(showCopiedFeedback ? "Copied!" : "Copy")
                            .font(.bondCaption)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(showCopiedFeedback ? .bondAccentTeal : .white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.bondCard)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(showCopiedFeedback ? Color.bondAccentTeal : Color.bondBorderLight, lineWidth: 1)
                    )
                }
                .premiumButton(scale: 0.95)

                Spacer()

                // Saved date
                Text(suggestion.savedAt.formatted(.relative(presentation: .named)))
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)

                // Delete button
                Button {
                    haptic(.warning)
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.bondTextMuted)
                        .frame(width: 36, height: 36)
                        .background(Color.bondCard)
                        .clipShape(Circle())
                }
                .premiumButton(scale: 0.9)
            }
        }
        .padding(20)
        .background(Color.bondCard)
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
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Extension for category color (if not defined)
extension SuggestionCategory {
    var color: Color {
        switch self {
        case .text: return .bondAccentTeal
        case .date: return .bondAccentCoral
        case .gift: return .bondAccentPurple
        case .periodCare: return .bondAccentCoral
        }
    }
}

#Preview {
    FavoritesView()
        .modelContainer(for: [SavedSuggestion.self], inMemory: true)
}
