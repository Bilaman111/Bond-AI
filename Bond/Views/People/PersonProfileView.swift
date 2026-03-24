//
//  PersonProfileView.swift
//  Bond
//
//  Detailed profile view for a person with tabs
//

import SwiftUI
import SwiftData

struct PersonProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var premiumManager: PremiumManager

    @Bindable var person: Person

    @State private var selectedTab: ProfileTab = .overview
    @State private var showingEditPerson = false
    @State private var showingAddMemory = false
    @State private var showingAddDate = false
    @State private var showingSuggestions = false
    @State private var showingDeleteConfirmation = false
    @State private var showingZodiacCompatibility = false
    @State private var memoryToEdit: Memory?
    @State private var dateToEdit: ImportantDate?
    @State private var showingPhoneError = false
    @State private var showingProNudge = false
    @State private var selectedSuggestionCategory: SuggestionCategory?
    @AppStorage("hasUsedSuggestions") private var hasUsedSuggestions = false
    @AppStorage("suggestionUsageCount") private var suggestionUsageCount = 0

    enum ProfileTab: String, CaseIterable {
        case overview = "Overview"
        case toRemember = "Details"
        case dates = "Dates"
    }

    var body: some View {
        GeometryReader { geometry in
            let isIPad = geometry.size.width > 600
            let maxContentWidth: CGFloat = isIPad ? 600 : .infinity

            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        // Header with avatar and actions
                        headerSection

                        // Name and tags
                        nameSection

                        // Tab selector
                        tabSelector

                        // Content based on tab
                        tabContent
                    }
                    .frame(maxWidth: maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 100)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showingEditPerson) {
            BouncySheetContent {
                EditPersonView(person: person)
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingAddMemory) {
            BouncySheetContent {
                AddMemoryView(person: person)
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingAddDate) {
            BouncySheetContent {
                AddImportantDateView(person: person)
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingSuggestions, onDismiss: {
            // Clear selected category
            selectedSuggestionCategory = nil
            // Track suggestion usage for Pro nudge
            suggestionUsageCount += 1
            // Show Pro nudge every 3rd use for free users
            if !premiumManager.isPremium && suggestionUsageCount % 3 == 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showingProNudge = true
                }
            }
        }) {
            BouncySheetContent {
                SuggestionsView(person: person, initialCategory: selectedSuggestionCategory)
            }
            .presentationCornerRadius(32)
        }
        .confirmationDialog(
            "Delete \(person.name)?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                deletePerson()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete all memories and dates for this person.")
        }
        .sheet(item: $memoryToEdit) { memory in
            BouncySheetContent {
                EditMemoryView(memory: memory)
            }
            .presentationCornerRadius(32)
        }
        .sheet(item: $dateToEdit) { date in
            BouncySheetContent {
                EditImportantDateView(date: date)
            }
            .presentationCornerRadius(32)
        }
        .sheet(isPresented: $showingZodiacCompatibility) {
            BouncySheetContent {
                ZodiacCompatibilityView(person: person)
            }
            .presentationCornerRadius(32)
        }
        .alert("Unable to Complete Action", isPresented: $showingPhoneError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please check the phone number is valid and try again.")
        }
        .sheet(isPresented: $showingProNudge) {
            ProNudgeSheet()
                .presentationDetents([.height(380)])
                .presentationCornerRadius(32)
        }
    }

    // MARK: - Header Section
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            // Back button
            Button {
                haptic(.light)
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.bondCard)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.bondBorderLight, lineWidth: 1))
            }
            .premiumButton()

            Spacer()

            // More options
            Menu {
                Button {
                    showingEditPerson = true
                } label: {
                    Label("Edit Profile", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete Person", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.bondCard)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.bondBorderLight, lineWidth: 1))
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 60)
        .padding(.bottom, 16)
    }

    // MARK: - Name Section
    private var nameSection: some View {
        VStack(spacing: 16) {
            HStack(alignment: .bottom) {
                // Avatar
                ZStack(alignment: .bottomTrailing) {
                    PersonAvatar(person: person, size: 112)

                    if person.zodiacSign != .unknown {
                        Button {
                            haptic(.light)
                            showingZodiacCompatibility = true
                        } label: {
                            Text(person.zodiacSign.symbol)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.bondCard)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.bondBorderLight, lineWidth: 1)
                                )
                        }
                        .offset(x: 8, y: 8)
                    }
                }

                Spacer()

                // Quick action buttons
                HStack(spacing: 12) {
                    Button {
                        haptic(.light)
                        callPerson()
                    } label: {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.black)
                            .frame(width: 48, height: 48)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .white.opacity(0.3), radius: 10)
                    }
                    .disabled(person.phoneNumber?.isEmpty != false)
                    .opacity(person.phoneNumber?.isEmpty != false ? 0.5 : 1.0)
                    .premiumButton()

                    Button {
                        haptic(.light)
                        messagePerson()
                    } label: {
                        Image(systemName: "message.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                            .frame(width: 48, height: 48)
                            .background(Color.bondCard)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.bondBorder, lineWidth: 1)
                            )
                    }
                    .disabled(person.phoneNumber?.isEmpty != false)
                    .opacity(person.phoneNumber?.isEmpty != false ? 0.5 : 1.0)
                    .premiumButton()
                }
            }

            // Name
            VStack(alignment: .leading, spacing: 8) {
                Text(person.name)
                    .font(.bondHero)
                    .foregroundColor(.white)
                    .lineLimit(2)

                // Relationship badge only (removed online status for cleaner UI)
                Text(person.relationshipType.displayName)
                    .font(.bondCaption)
                    .textCase(.uppercase)
                    .tracking(0.5)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(person.relationshipType.color)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    // MARK: - Tab Selector
    private var tabSelector: some View {
        HStack(spacing: 8) {
            ForEach(ProfileTab.allCases, id: \.self) { tab in
                Button {
                    haptic(.selection)
                    withAnimation(.smoothSpring) {
                        selectedTab = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.bondCaption)
                        .fontWeight(.semibold)
                        .foregroundColor(selectedTab == tab ? .black : .bondTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(selectedTab == tab ? Color.white : Color.bondCard)
                        )
                        .overlay(
                            Capsule()
                                .stroke(selectedTab == tab ? Color.clear : Color.bondBorder, lineWidth: 1)
                        )
                }
                .premiumButton(scale: 0.97)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    // MARK: - Tab Content
    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .overview:
            OverviewTabView(
                person: person,
                onAddMemory: { showingAddMemory = true },
                onAddDate: { showingAddDate = true },
                onEditMemory: { memoryToEdit = $0 },
                onOpenSuggestions: { category in
                    selectedSuggestionCategory = category
                    showingSuggestions = true
                },
                onGoToDetails: {
                    selectedTab = .toRemember
                    // Small delay to let tab switch, then open add memory
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showingAddMemory = true
                    }
                }
            )
        case .toRemember:
            NotesTabView(
                person: person,
                onAddMemory: { showingAddMemory = true },
                onEditMemory: { memoryToEdit = $0 }
            )
        case .dates:
            DatesTabView(
                person: person,
                onAddDate: { showingAddDate = true },
                onEditDate: { dateToEdit = $0 }
            )
        }
    }

    // MARK: - Actions
    private func deletePerson() {
        modelContext.delete(person)
        dismiss()
    }

    private func callPerson() {
        guard let phone = person.phoneNumber, !phone.isEmpty else {
            showingPhoneError = true
            return
        }

        // Clean phone number: keep only digits and +
        let cleanedPhone = phone.filter { $0.isNumber || $0 == "+" }

        guard !cleanedPhone.isEmpty else {
            showingPhoneError = true
            return
        }

        // Use telprompt: to show confirmation dialog before calling
        if let url = URL(string: "telprompt://\(cleanedPhone)") {
            openURL(url)
        } else {
            showingPhoneError = true
        }
    }

    private func messagePerson() {
        guard let phone = person.phoneNumber, !phone.isEmpty else {
            showingPhoneError = true
            return
        }

        // Clean phone number: keep only digits and +
        let cleanedPhone = phone.filter { $0.isNumber || $0 == "+" }

        guard !cleanedPhone.isEmpty else {
            showingPhoneError = true
            return
        }

        if let url = URL(string: "sms:\(cleanedPhone)") {
            openURL(url)
        } else {
            showingPhoneError = true
        }
    }
}

// MARK: - Supporting Views (kept for backward compatibility)

struct UpcomingDateCard: View {
    let date: ImportantDate
    let personName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: date.dateType.icon)
                        .foregroundColor(date.dateType.color)

                    Text("Upcoming")
                        .font(.bondCaption)
                        .textCase(.uppercase)
                        .tracking(0.5)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.05))
                .clipShape(Capsule())

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(date.date.formatted(.dateTime.month(.abbreviated)))
                        .font(.bondMicro)
                        .textCase(.uppercase)
                        .foregroundColor(.black.opacity(0.5))

                    Text(date.date.formatted(.dateTime.day()))
                        .font(.bondTitle2)
                        .foregroundColor(.black)
                }
                .padding(12)
                .background(Color.black)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                Text(date.displayTitle)
                    .font(.bondTitle1)
                    .foregroundColor(.black)

                HStack(spacing: 8) {
                    if let days = date.daysUntil {
                        Text("In \(days) days")
                            .font(.bondBody)
                            .foregroundColor(.black.opacity(0.6))
                    }
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 200)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 32))
    }
}

struct MemoryCard: View {
    let memory: Memory

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: memory.type.icon)
                    .foregroundColor(memory.type.color)
                    .frame(width: 40, height: 40)
                    .background(memory.type.color.opacity(0.2))
                    .clipShape(Circle())

                Spacer()
            }

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                Text(memory.type.displayName)
                    .font(.bondMicro)
                    .textCase(.uppercase)
                    .tracking(1)
                    .foregroundColor(.bondTextMuted)

                Text(memory.text)
                    .font(.bondSubhead)
                    .foregroundColor(.white)
                    .lineLimit(2)
            }
        }
        .padding(16)
        .frame(minHeight: 160)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

struct MemoryRowView: View {
    let memory: Memory
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: memory.type.icon)
                .foregroundColor(memory.type.color)
                .frame(width: 40, height: 40)
                .background(memory.type.color.opacity(0.2))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(memory.type.displayName)
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)

                Text(memory.text)
                    .font(.bondBody)
                    .foregroundColor(.white)

                if !memory.tags.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(memory.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.white.opacity(0.05))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.top, 4)
                }
            }

            Spacer()

            Menu {
                Button {
                    onEdit()
                } label: {
                    Label("Edit", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16))
                    .foregroundColor(.bondTextMuted)
                    .frame(width: 32, height: 32)
            }
        }
        .padding(16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

struct ImportantDateRow: View {
    let date: ImportantDate
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: date.dateType.icon)
                .foregroundColor(date.dateType.color)
                .frame(width: 48, height: 48)
                .background(date.dateType.color.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(date.displayTitle)
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text(date.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }

            Spacer()

            Text(date.daysUntilText)
                .font(.bondCaption)
                .foregroundColor(date.dateType.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(date.dateType.color.opacity(0.1))
                .clipShape(Capsule())

            Menu {
                Button {
                    onEdit()
                } label: {
                    Label("Edit", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16))
                    .foregroundColor(.bondTextMuted)
                    .frame(width: 32, height: 32)
            }
        }
        .padding(16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

#Preview {
    PersonProfileView(person: Person.preview)
        .modelContainer(for: [Person.self, Memory.self, ImportantDate.self], inMemory: true)
}
