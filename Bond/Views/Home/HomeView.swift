//
//  HomeView.swift
//  Bond
//
//  Main home dashboard showing people grid and upcoming dates
//

import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var premiumManager: PremiumManager
    @EnvironmentObject private var celebrationManager: CelebrationManager
    @Query(sort: \Person.name) private var people: [Person]
    @Query private var allDates: [ImportantDate]
    @Query private var allReminders: [CustomReminder]

    @State private var searchText = ""
    @State private var selectedFilter: RelationshipType? = nil
    @State private var showingAddPerson = false
    @State private var showingPaywall = false
    @State private var selectedPerson: Person?
    @State private var upcomingDaysRange = 7
    @State private var isSearching = false
    @FocusState private var isSearchFocused: Bool
    @AppStorage("hasSeenProNudgePeople") private var hasSeenProNudgePeople = false
    @AppStorage("hasMigratedBirthdayDates_v2") private var hasMigratedBirthdayDates = false
    @State private var previousPeopleCount = 0

    /// Whether to show the Pro education nudge in the people section
    private var shouldShowProNudge: Bool {
        !premiumManager.isPremium &&
        people.count == 1 &&
        !hasSeenProNudgePeople
    }

    /// Attempt to add a person - shows paywall if user already has 1 person and isn't Pro
    private func attemptAddPerson() {
        if premiumManager.requiresProToAddPerson(currentCount: people.count) {
            showingPaywall = true
        } else {
            showingAddPerson = true
        }
    }

    var filteredPeople: [Person] {
        var result = people

        if let filter = selectedFilter {
            result = result.filter { $0.relationshipType == filter }
        }

        if !searchText.isEmpty {
            result = result.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }

        return result
    }

    var upcomingItems: [UpcomingItem] {
        let calendar = Calendar.current
        let now = calendar.startOfDay(for: Date())
        let maxDays = min(upcomingDaysRange, 30)
        let endDate = calendar.date(byAdding: .day, value: maxDays, to: now) ?? now

        var items: [UpcomingItem] = []

        // Add all important dates (including birthdays stored in importantDates)
        for date in allDates {
            guard let next = date.nextOccurrence, next >= now, next <= endDate else { continue }
            items.append(.importantDate(date))
        }

        // Get upcoming reminders
        for reminder in allReminders {
            guard reminder.isActive,
                  let next = reminder.nextOccurrence,
                  next >= now,
                  next <= endDate else { continue }
            items.append(.reminder(reminder))
        }

        // Sort by next occurrence
        return items.sorted { a, b in
            guard let aNext = a.nextOccurrence, let bNext = b.nextOccurrence else { return false }
            return aNext < bNext
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let isIPad = geometry.size.width > 600
                let maxContentWidth: CGFloat = isIPad ? 700 : .infinity

                ZStack {
                    Color.bondBackground
                        .ignoresSafeArea()

                    ScrollView {
                        VStack(spacing: 0) {
                            // Header
                            headerView

                            // Filter chips
                            filterChipsView

                            // Upcoming dates & reminders module
                            if !upcomingItems.isEmpty {
                                upcomingModule
                            }

                            // People grid
                            peopleGridView
                        }
                        .frame(maxWidth: maxContentWidth)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 120)
                    }

                    // Floating Add Button
                    if !people.isEmpty {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                floatingAddButton
                                    .padding(.trailing, isIPad ? max(24, (geometry.size.width - maxContentWidth) / 2 + 24) : 24)
                                    .padding(.bottom, 100)
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showingAddPerson) {
                BouncySheetContent {
                    AddPersonView()
                }
                .presentationCornerRadius(32)
            }
            .onChange(of: showingAddPerson) { wasShowing, isNowShowing in
                // When AddPerson sheet closes, check if a person was added
                if wasShowing && !isNowShowing && people.count > previousPeopleCount {
                    celebrationManager.personAdded()
                }
            }
            .onAppear {
                previousPeopleCount = people.count
            }
            .task {
                // One-time migration: clean up duplicate birthday ImportantDates
                guard !hasMigratedBirthdayDates else { return }

                // First, delete ALL orphan birthday ImportantDates (no person attached)
                for date in allDates where date.dateType == .birthday && date.person == nil {
                    modelContext.delete(date)
                }

                // For each person, keep only one birthday ImportantDate
                for person in people {
                    let birthdayDates = person.importantDates.filter { $0.dateType == .birthday }

                    if birthdayDates.count > 1 {
                        // Keep first, delete rest
                        for duplicateDate in birthdayDates.dropFirst() {
                            modelContext.delete(duplicateDate)
                        }
                    }

                    // Ensure person has exactly one birthday date
                    person.ensureBirthdayImportantDate()
                }

                hasMigratedBirthdayDates = true
            }
            .onChange(of: people.count) { oldCount, newCount in
                previousPeopleCount = newCount
            }
            .sheet(isPresented: $showingPaywall) {
                BouncySheetContent {
                    BondPaywallView()
                }
                .presentationCornerRadius(32)
                .onDisappear {
                    // After paywall dismisses, check if user is now Pro and show AddPerson
                    if premiumManager.isPremium {
                        showingAddPerson = true
                    }
                }
            }
            .navigationDestination(item: $selectedPerson) { person in
                PersonProfileView(person: person)
            }
            .sheet(item: $reminderToEdit) { reminder in
                EditReminderView(reminder: reminder)
                    .presentationCornerRadius(32)
            }
        }
    }

    // MARK: - Header
    private var headerView: some View {
        VStack(spacing: 12) {
            HStack {
                if isSearching {
                    // Back button when searching
                    Button {
                        haptic(.light)
                        withAnimation(.smoothSpring) {
                            isSearching = false
                            searchText = ""
                            isSearchFocused = false
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color.bondCard)
                            )
                    }
                    .premiumButton()
                } else {
                    // Logo and tagline
                    VStack(alignment: .leading, spacing: 6) {
                        BondLogoView(size: 68, showText: false, showGlow: true)

                        Text("Nurture your relationships.")
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)
                    }
                    .scaleFadeIn(delay: 0.05)
                }

                Spacer()

                // Search button
                Button {
                    haptic(.light)
                    withAnimation(.smoothSpring) {
                        isSearching.toggle()
                        if isSearching {
                            isSearchFocused = true
                        } else {
                            searchText = ""
                            isSearchFocused = false
                        }
                    }
                } label: {
                    Image(systemName: isSearching ? "xmark" : "magnifyingglass")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(isSearching ? .white : .bondTextSecondary)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(isSearching ? Color.bondAccentCoral.opacity(0.2) : Color.bondCard)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.1), Color.clear],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1
                                        )
                                )
                        )
                }
                .accessibilityLabel(isSearching ? "Close search" : "Search people")
                .premiumButton()
                .scaleFadeIn(delay: 0.1)
            }

            // Search bar
            if isSearching {
                searchBar
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .top)),
                        removal: .opacity
                    ))
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .foregroundColor(.bondTextMuted)

            TextField("Search people...", text: $searchText)
                .font(.bondBody)
                .foregroundColor(.white)
                .focused($isSearchFocused)
                .submitLabel(.search)

            if !searchText.isEmpty {
                Button {
                    haptic(.light)
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.bondTextMuted)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    // MARK: - Filter Chips
    private var filterChipsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                filterChip(title: "All", isSelected: selectedFilter == nil) {
                    selectedFilter = nil
                }

                ForEach(RelationshipType.allCases, id: \.self) { type in
                    filterChip(title: type.displayName, isSelected: selectedFilter == type, color: type.color) {
                        selectedFilter = type
                    }
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 16)
    }

    private func filterChip(title: String, isSelected: Bool, color: Color = .white, action: @escaping () -> Void) -> some View {
        Button {
            haptic(.selection)
            withAnimation(.smoothSpring) {
                action()
            }
        } label: {
            Text(title)
                .font(.bondCaption)
                .fontWeight(.semibold)
                .foregroundColor(isSelected ? .black : .bondTextSecondary)
                .padding(.horizontal, 18)
                .frame(height: 38)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.white : Color.bondCard)
                        .shadow(color: isSelected ? color.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
                )
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? Color.clear : Color.bondBorderLight,
                            lineWidth: 1
                        )
                )
        }
        .accessibilityLabel("Filter by \(title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .premiumButton(scale: 0.95)
    }

    // MARK: - Upcoming Module (Dates & Reminders)
    private var upcomingModule: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with toggle
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.bondAccentTeal)

                    Text("Happening Soon")
                        .font(.bondLabel)
                        .foregroundColor(.bondTextSecondary)
                        .textCase(.uppercase)
                        .tracking(1.2)
                }

                Spacer()

                // 7/30 day toggle
                HStack(spacing: 0) {
                    Button {
                        haptic(.selection)
                        withAnimation(.smoothSpring) { upcomingDaysRange = 7 }
                    } label: {
                        Text("7d")
                            .font(.bondCaption)
                            .fontWeight(.semibold)
                            .foregroundColor(upcomingDaysRange == 7 ? .black : .bondTextMuted)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(upcomingDaysRange == 7 ? Color.white : Color.clear)
                            .clipShape(Capsule())
                    }

                    Button {
                        haptic(.selection)
                        withAnimation(.smoothSpring) { upcomingDaysRange = 30 }
                    } label: {
                        Text("30d")
                            .font(.bondCaption)
                            .fontWeight(.semibold)
                            .foregroundColor(upcomingDaysRange == 30 ? .black : .bondTextMuted)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(upcomingDaysRange == 30 ? Color.white : Color.clear)
                            .clipShape(Capsule())
                    }
                }
                .padding(4)
                .background(Color.bondCard)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.bondBorderLight, lineWidth: 1)
                )
            }
            .padding(.horizontal, 24)

            // Featured upcoming item card (first one)
            if let firstItem = upcomingItems.first {
                featuredItemCard(firstItem)
                    .padding(.horizontal, 24)
            }

            // Additional items (if more than one)
            if upcomingItems.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(upcomingItems.dropFirst().prefix(5)) { item in
                            smallItemCard(item)
                        }
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private func featuredItemCard(_ item: UpcomingItem) -> some View {
        switch item {
        case .importantDate(let date):
            featuredDateCard(date)
        case .reminder(let reminder):
            featuredReminderCard(reminder)
        }
    }

    private func featuredDateCard(_ date: ImportantDate) -> some View {
        Button {
            if let person = date.person {
                selectedPerson = person
            }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    if let person = date.person {
                        PersonAvatar(person: person, size: 56)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(person.relationshipType.displayName)
                                .font(.bondMicro)
                                .foregroundColor(person.relationshipType.color)
                                .textCase(.uppercase)
                                .tracking(1)

                            Text(person.name)
                                .font(.bondTitle2)
                                .foregroundColor(.white)
                        }
                    }

                    Spacer()

                    Text(date.daysUntilText)
                        .font(.bondCaption)
                        .foregroundColor(.bondPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.bondCard.opacity(0.8))
                        .clipShape(Capsule())
                }
                .padding(.bottom, 16)

                HStack(spacing: 16) {
                    Image(systemName: date.dateType.icon)
                        .font(.system(size: 24))
                        .foregroundColor(.bondPrimary)
                        .frame(width: 48, height: 48)
                        .background(Color.bondPrimary.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(date.displayTitle)
                            .font(.bondSubhead)
                            .foregroundColor(.white)

                        Text(date.dateType == .birthday ? "Time to plan something special?" : "Mark your calendar")
                            .font(.bondCaption)
                            .foregroundColor(.bondTextMuted)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(
                        colors: [Color.bondPrimary.opacity(0.1), Color.clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.bondPrimary.opacity(0.2), lineWidth: 1)
                )
            }
            .padding(20)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .overlay(
                RoundedRectangle(cornerRadius: 32)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    @State private var reminderToEdit: CustomReminder?

    private func featuredReminderCard(_ reminder: CustomReminder) -> some View {
        HStack(spacing: 14) {
            // Tappable area for editing (left side)
            Button {
                haptic(.light)
                reminderToEdit = reminder
            } label: {
                HStack(spacing: 14) {
                    // Bell icon
                    ZStack {
                        Circle()
                            .fill(Color.bondAccentTeal.opacity(0.15))
                            .frame(width: 44, height: 44)

                        Image(systemName: "bell.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.bondAccentTeal)
                    }

                    // Content
                    VStack(alignment: .leading, spacing: 4) {
                        Text(reminder.title)
                            .font(.bondSubhead)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        HStack(spacing: 6) {
                            Image(systemName: reminder.recurrenceType.icon)
                                .font(.system(size: 11))
                                .foregroundColor(.bondTextMuted)

                            Text(reminder.recurrenceDescription)
                                .font(.bondCaption)
                                .foregroundColor(.bondTextMuted)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())

            // Right side: days badge + mark done button
            VStack(alignment: .trailing, spacing: 8) {
                Text(reminder.daysUntilText)
                    .font(.bondMicro)
                    .fontWeight(.semibold)
                    .foregroundColor(.bondAccentTeal)

                Button {
                    haptic(.success)
                    withAnimation(.smoothSpring) {
                        reminder.markCompleted()
                    }
                } label: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.bondAccentTeal)
                        .background(
                            Circle()
                                .fill(Color.bondAccentTeal.opacity(0.15))
                                .frame(width: 36, height: 36)
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func smallItemCard(_ item: UpcomingItem) -> some View {
        switch item {
        case .importantDate(let date):
            smallDateCard(date)
        case .reminder(let reminder):
            smallReminderCard(reminder)
        }
    }

    private func smallDateCard(_ date: ImportantDate) -> some View {
        Button {
            if let person = date.person {
                selectedPerson = person
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    if let person = date.person {
                        PersonAvatar(person: person, size: 40)

                        Spacer()

                        Text(date.daysUntilText)
                            .font(.bondMicro)
                            .foregroundColor(date.dateType.color)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(date.person?.name ?? "")
                        .font(.bondSubhead)
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(date.displayTitle)
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }
            }
            .padding(16)
            .frame(width: 160)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    private func smallReminderCard(_ reminder: CustomReminder) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top section - tappable for edit
            Button {
                haptic(.light)
                reminderToEdit = reminder
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        ZStack {
                            Circle()
                                .fill(Color.bondAccentTeal.opacity(0.15))
                                .frame(width: 32, height: 32)

                            Image(systemName: "bell.fill")
                                .font(.system(size: 14))
                                .foregroundColor(.bondAccentTeal)
                        }

                        Spacer()

                        Text(reminder.daysUntilText)
                            .font(.bondMicro)
                            .foregroundColor(.bondAccentTeal)
                    }

                    Text(reminder.title)
                        .font(.bondCaption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())

            // Bottom row with checkmark
            HStack {
                Text(reminder.recurrenceDescription)
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
                    .lineLimit(1)

                Spacer()

                Button {
                    haptic(.success)
                    withAnimation(.smoothSpring) {
                        reminder.markCompleted()
                    }
                } label: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.bondAccentTeal)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(16)
        .frame(width: 150)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - People Grid
    private var peopleGridView: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 8) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.bondAccentCoral)

                Text("Your Circle")
                    .font(.bondLabel)
                    .foregroundColor(.bondTextSecondary)
                    .textCase(.uppercase)
                    .tracking(1.2)

                Spacer()
            }
            .padding(.horizontal, 24)

            // Pro education nudge - show after first person added
            if shouldShowProNudge {
                proNudgeCard
                    .scaleFadeIn(delay: 0.15)
            }

            if people.isEmpty {
                emptyStateView
                    .scaleFadeIn(delay: 0.2, scale: 0.95)
            } else {
                VStack(spacing: 16) {
                    // People Grid
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 16),
                        GridItem(.flexible(), spacing: 16)
                    ], spacing: 16) {
                        // People Cards with staggered animation
                        ForEach(Array(filteredPeople.enumerated()), id: \.element.id) { index, person in
                            Button {
                                haptic(.medium)
                                selectedPerson = person
                            } label: {
                                PersonCardView(person: person)
                            }
                            .accessibilityLabel("\(person.name), \(person.relationshipType.displayName)")
                            .accessibilityHint("View \(person.name)'s profile")
                            .premiumButton(scale: 0.97)
                            .scaleFadeIn(delay: 0.1 + Double(index) * 0.05, scale: 0.9)
                        }
                    }
                }
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: - Pro Education Nudge Card
    private var proNudgeCard: some View {
        Button {
            haptic(.light)
            showingPaywall = true
            hasSeenProNudgePeople = true
        } label: {
            HStack(spacing: 14) {
                // Icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.bondAccentPurple.opacity(0.25), .bondAccentTeal.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)

                    Image(systemName: "person.3.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.bondAccentPurple, .bondAccentTeal],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Add more people with Bond Pro")
                        .font(.bondSubhead)
                        .foregroundColor(.white)

                    Text("Track unlimited relationships")
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.bondTextMuted)
            }
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        LinearGradient(
                            colors: [.bondAccentPurple.opacity(0.3), .bondAccentTeal.opacity(0.2)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 1
                    )
            )
        }
        .premiumButton()
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 64))
                .foregroundColor(.bondTextMuted)

            VStack(spacing: 8) {
                Text("Add someone you care about")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text("Start building meaningful connections")
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
            }

            Button {
                attemptAddPerson()
            } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Add Person")
                }
                .font(.bondSubhead)
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .frame(height: 56)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 28)
                            .fill(LinearGradient.bondGradientBorder)
                            .padding(1)
                        RoundedRectangle(cornerRadius: 27)
                            .fill(Color.bondBackground)
                            .padding(2)
                    }
                )
            }
        }
        .padding(.vertical, 48)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Floating Add Button
    private var floatingAddButton: some View {
        Button {
            haptic(.medium)
            attemptAddPerson()
        } label: {
            ZStack {
                // Outer glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.bondAccentTeal.opacity(0.3), Color.clear],
                            center: .center,
                            startRadius: 25,
                            endRadius: 50
                        )
                    )
                    .frame(width: 80, height: 80)

                // Main button
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.bondBackground)
                    .frame(width: 64, height: 64)
                    .background(
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.white, Color(white: 0.95)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .clipShape(Circle())
                    .shadow(color: .white.opacity(0.4), radius: 15, x: 0, y: 0)
                    .shadow(color: .bondAccentTeal.opacity(0.3), radius: 25, x: 0, y: 8)
            }
        }
        .accessibilityLabel("Add new person")
        .accessibilityHint("Opens form to add a new person to your circle")
        .premiumButton(scale: 0.9)
        .pulse(scale: 1.03, duration: 2.5)
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [Person.self, Memory.self, ImportantDate.self], inMemory: true)
}
