//
//  AddFavoriteView.swift
//  Bond
//
//  Form for manually adding a favorite text, date idea, or gift idea
//

import SwiftUI
import SwiftData

struct AddFavoriteView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var text = ""
    @State private var selectedCategory: SuggestionCategory = .text

    // Categories available for manual entry
    private let categories: [SuggestionCategory] = [.text, .date, .gift]

    private var isValid: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Category picker
                        categorySection

                        // Text input
                        textInputSection

                        // Tips section
                        tipsSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 120)
                }

                // Bottom save button
                VStack {
                    Spacer()
                    saveButton
                }
            }
            .navigationTitle("Add Favorite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Category Section
    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Category")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            HStack(spacing: 12) {
                ForEach(categories, id: \.self) { category in
                    categoryButton(for: category)
                }
            }
        }
    }

    private func categoryButton(for category: SuggestionCategory) -> some View {
        Button {
            haptic(.selection)
            withAnimation(.smoothSpring) {
                selectedCategory = category
            }
        } label: {
            VStack(spacing: 12) {
                Image(systemName: category.icon)
                    .font(.system(size: 24))
                    .foregroundColor(selectedCategory == category ? .black : category.color)
                    .frame(width: 56, height: 56)
                    .background(
                        selectedCategory == category
                            ? Color.white
                            : category.color.opacity(0.15)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Text(category.displayName)
                    .font(.bondCaption)
                    .fontWeight(.semibold)
                    .foregroundColor(selectedCategory == category ? .white : .bondTextSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(selectedCategory == category ? Color.bondCard : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                selectedCategory == category ? category.color : Color.bondBorder,
                                lineWidth: selectedCategory == category ? 2 : 1
                            )
                    )
            )
        }
        .premiumButton(scale: 0.97)
    }

    // MARK: - Text Input Section
    private var textInputSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(inputLabel)
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholderText)
                        .font(.bondBody)
                        .foregroundColor(.bondTextMuted)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 18)
                }

                TextEditor(text: $text)
                    .font(.bondBody)
                    .foregroundColor(.white)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
            }
            .frame(minHeight: 150)
            .background(Color.bondInput)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    private var inputLabel: String {
        switch selectedCategory {
        case .text: return "Your Message"
        case .date: return "Date Idea"
        case .gift: return "Gift Idea"
        default: return "Your Favorite"
        }
    }

    private var placeholderText: String {
        switch selectedCategory {
        case .text:
            return "Write a message template you'd like to save for later..."
        case .date:
            return "Describe a date idea you'd like to remember..."
        case .gift:
            return "Note a gift idea you'd like to save..."
        default:
            return "Enter your favorite..."
        }
    }

    // MARK: - Tips Section
    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(.bondAccentTeal)

                Text("Tips")
                    .font(.bondCaption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
            }

            Text(tipText)
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    private var tipText: String {
        switch selectedCategory {
        case .text:
            return "Save message templates that work well. You can copy them later and personalize for different people."
        case .date:
            return "Keep track of date ideas you discover. Include location, activities, or what makes it special."
        case .gift:
            return "Note gift ideas when inspiration strikes. Add details like where to buy or who it would be perfect for."
        default:
            return "Save favorites you'd like to remember and reuse."
        }
    }

    // MARK: - Save Button
    private var saveButton: some View {
        Button {
            saveFavorite()
        } label: {
            HStack {
                Image(systemName: "star.fill")
                Text("Save to Favorites")
                    .font(.bondSubhead)
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 30))
        }
        .disabled(!isValid)
        .opacity(isValid ? 1 : 0.5)
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
        .background(
            LinearGradient(
                colors: [.clear, .bondBackground, .bondBackground],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    // MARK: - Save
    private func saveFavorite() {
        guard isValid else { return }

        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)

        let favorite = SavedSuggestion(
            text: trimmedText,
            category: selectedCategory
        )

        modelContext.insert(favorite)
        haptic(.success)
        dismiss()
    }
}

#Preview {
    AddFavoriteView()
        .modelContainer(for: [SavedSuggestion.self], inMemory: true)
}
