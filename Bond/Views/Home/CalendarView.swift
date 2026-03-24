//
//  CalendarView.swift
//  Bond
//
//  Upcoming dates view showing important dates and custom reminders
//

import SwiftUI
import SwiftData

// MARK: - Upcoming Item Protocol
enum UpcomingItem: Identifiable {
    case importantDate(ImportantDate)
    case reminder(CustomReminder)

    var id: UUID {
        switch self {
        case .importantDate(let date): return date.id
        case .reminder(let reminder): return reminder.id
        }
    }

    var nextOccurrence: Date? {
        switch self {
        case .importantDate(let date): return date.nextOccurrence
        case .reminder(let reminder): return reminder.nextOccurrence
        }
    }

    var daysUntilText: String {
        switch self {
        case .importantDate(let date): return date.daysUntilText
        case .reminder(let reminder): return reminder.daysUntilText
        }
    }
}

struct CalendarView: View {
    @Query(sort: \ImportantDate.date) private var allDates: [ImportantDate]
    @Query private var allReminders: [CustomReminder]

    @State private var showAddReminder = false
    @State private var addButtonGlow = false

    var body: some View {
        GeometryReader { geometry in
            let isIPad = geometry.size.width > 600
            let maxContentWidth: CGFloat = isIPad ? 600 : .infinity

            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 28) {
                        // Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Upcoming")
                                    .font(.bondTitle1)
                                    .foregroundColor(.white)

                                Text("Never miss a moment.")
                                    .font(.bondCaption)
                                    .foregroundColor(.bondTextMuted)
                            }

                            Spacer()

                            // Add reminder button with animation
                            addReminderButton

                            // Count badge
                            if !allUpcomingItems.isEmpty {
                                Text("\(allUpcomingItems.count)")
                                    .font(.bondCaption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.black)
                                    .frame(width: 32, height: 32)
                                    .background(Color.white)
                                    .clipShape(Circle())
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 16)

                        if allUpcomingItems.isEmpty {
                            emptyState
                        } else {
                            // This Week
                            if !thisWeekItems.isEmpty {
                                itemSection(title: "This Week", icon: "flame.fill", color: .bondAccentCoral, items: thisWeekItems)
                            }

                            // This Month
                            if !thisMonthItems.isEmpty {
                                itemSection(title: "This Month", icon: "calendar", color: .bondAccentTeal, items: thisMonthItems)
                            }

                            // Later
                            if !laterItems.isEmpty {
                                itemSection(title: "Later", icon: "clock.fill", color: .bondTextMuted, items: laterItems)
                            }
                        }
                    }
                    .frame(maxWidth: maxContentWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 120)
                }
            }
        }
        .sheet(isPresented: $showAddReminder) {
            AddReminderView()
        }
    }

    // MARK: - Computed Properties

    private var allUpcomingItems: [UpcomingItem] {
        let today = Calendar.current.startOfDay(for: Date())
        var items: [UpcomingItem] = []

        // Add all important dates (including birthdays stored in importantDates)
        for date in allDates {
            guard let next = date.nextOccurrence, next >= today else { continue }
            items.append(.importantDate(date))
        }

        // Get upcoming reminders
        for reminder in allReminders {
            guard reminder.isActive,
                  let next = reminder.nextOccurrence,
                  next >= today else { continue }
            items.append(.reminder(reminder))
        }

        // Sort by next occurrence
        return items.sorted { item1, item2 in
            guard let next1 = item1.nextOccurrence, let next2 = item2.nextOccurrence else {
                return false
            }
            return next1 < next2
        }
    }

    private var thisWeekItems: [UpcomingItem] {
        let weekFromNow = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
        return allUpcomingItems.filter { item in
            guard let next = item.nextOccurrence else { return false }
            return next <= weekFromNow
        }
    }

    private var thisMonthItems: [UpcomingItem] {
        let weekFromNow = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
        let monthFromNow = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
        return allUpcomingItems.filter { item in
            guard let next = item.nextOccurrence else { return false }
            return next > weekFromNow && next <= monthFromNow
        }
    }

    private var laterItems: [UpcomingItem] {
        let monthFromNow = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
        return allUpcomingItems.filter { item in
            guard let next = item.nextOccurrence else { return false }
            return next > monthFromNow
        }
    }

    // MARK: - Add Reminder Button
    private var addReminderButton: some View {
        Button {
            haptic(.light)
            showAddReminder = true
        } label: {
            ZStack {
                // Outer pulsing glow ring
                Circle()
                    .fill(Color.bondAccentTeal.opacity(0.2))
                    .frame(width: 52, height: 52)
                    .scaleEffect(addButtonGlow ? 1.4 : 1.0)
                    .opacity(addButtonGlow ? 0 : 0.7)

                // Middle ring
                Circle()
                    .stroke(Color.bondAccentTeal.opacity(0.4), lineWidth: 2)
                    .frame(width: 46, height: 46)
                    .scaleEffect(addButtonGlow ? 1.15 : 1.0)
                    .opacity(addButtonGlow ? 0.3 : 0.6)

                // Main button
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(
                        LinearGradient(
                            colors: [.bondAccentTeal, .bondAccentTeal.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())
                    .shadow(color: .bondAccentTeal.opacity(addButtonGlow ? 0.7 : 0.4), radius: addButtonGlow ? 15 : 8)
            }
        }
        .premiumButton(scale: 0.95)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                addButtonGlow = true
            }
        }
    }

    // MARK: - Views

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

                Image(systemName: "bell.slash")
                    .font(.system(size: 40))
                    .foregroundColor(.bondTextMuted)
            }

            VStack(spacing: 8) {
                Text("Nothing scheduled yet")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text("Add important dates or create reminders to get started")
                    .font(.bondBody)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }

            Button {
                haptic(.medium)
                showAddReminder = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                    Text("Add Reminder")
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
            .premiumButton()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    private func itemSection(title: String, icon: String, color: Color, items: [UpcomingItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(color)

                Text(title)
                    .font(.bondLabel)
                    .foregroundColor(.bondTextSecondary)
                    .textCase(.uppercase)
                    .tracking(1.2)

                Spacer()

                Text("\(items.count)")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
            }
            .padding(.horizontal, 24)

            VStack(spacing: 12) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    UpcomingItemRowView(item: item)
                        .scaleFadeIn(delay: Double(index) * 0.05, scale: 0.95)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Upcoming Item Row (handles both dates and reminders)
struct UpcomingItemRowView: View {
    let item: UpcomingItem
    @State private var showEditReminder = false

    var body: some View {
        Group {
            switch item {
            case .importantDate(let date):
                importantDateRow(date)
            case .reminder(let reminder):
                reminderRow(reminder)
            }
        }
    }

    private func importantDateRow(_ date: ImportantDate) -> some View {
        HStack(spacing: 16) {
            // Person avatar
            if let person = date.person {
                PersonAvatar(person: person, size: 48)
            } else {
                Circle()
                    .fill(Color.bondCard)
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundColor(.bondTextMuted)
                    )
            }

            // Date info
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: date.dateType.icon)
                        .foregroundColor(date.dateType.color)
                        .font(.system(size: 14))

                    Text(date.displayTitle)
                        .font(.bondSubhead)
                        .foregroundColor(.white)
                }

                if let person = date.person {
                    Text(person.name)
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }
            }

            Spacer()

            // Days until
            VStack(alignment: .trailing, spacing: 2) {
                Text(date.daysUntilText)
                    .font(.bondCaption)
                    .foregroundColor(date.dateType.color)

                if let next = date.nextOccurrence {
                    Text(next.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.bondMicro)
                        .foregroundColor(.bondTextMuted)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(date.dateType.color.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    private func reminderRow(_ reminder: CustomReminder) -> some View {
        Button {
            haptic(.light)
            showEditReminder = true
        } label: {
            HStack(spacing: 16) {
                // Reminder icon
                ZStack {
                    Circle()
                        .fill(Color.bondAccentTeal.opacity(0.15))
                        .frame(width: 48, height: 48)

                    Image(systemName: "bell.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.bondAccentTeal)
                }

                // Reminder info
                VStack(alignment: .leading, spacing: 4) {
                    Text(reminder.title)
                        .font(.bondSubhead)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(reminder.recurrenceDescription)
                        .font(.bondCaption)
                        .foregroundColor(.bondTextMuted)
                }

                Spacer(minLength: 8)

                // Days until
                VStack(alignment: .trailing, spacing: 2) {
                    Text(reminder.daysUntilText)
                        .font(.bondCaption)
                        .foregroundColor(.bondAccentTeal)

                    if let next = reminder.nextOccurrence {
                        Text(next.formatted(.dateTime.month(.abbreviated).day()))
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.bondAccentTeal.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
            )
        }
        .sheet(isPresented: $showEditReminder) {
            EditReminderView(reminder: reminder)
        }
    }
}

#Preview {
    CalendarView()
        .modelContainer(for: [Person.self, Memory.self, ImportantDate.self, CustomReminder.self], inMemory: true)
}
