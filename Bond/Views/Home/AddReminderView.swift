//
//  AddReminderView.swift
//  Bond
//
//  Form for adding a custom recurring reminder
//

import SwiftUI

struct AddReminderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var note = ""
    @State private var selectedType: RecurrenceType = .oneTime
    @State private var interval = 3
    @State private var selectedWeekdays: Set<Int> = []
    @State private var startDate = Date()

    private var isValid: Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
        if trimmedTitle.isEmpty { return false }
        if selectedType == .specificWeekdays && selectedWeekdays.isEmpty { return false }
        return true
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Title input
                        titleInput

                        // Recurrence type selector
                        typeSelector

                        // Interval picker (for everyXDays)
                        if selectedType == .everyXDays {
                            intervalPicker
                        }

                        // Weekday selector (for specificWeekdays)
                        if selectedType == .specificWeekdays {
                            weekdaySelector
                        }

                        // Start date picker
                        startDatePicker

                        // Optional note
                        noteInput

                        // Info section
                        infoSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 48)
                }
            }
            .navigationTitle("New Reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.bondTextSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveReminder()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(isValid ? .bondAccentTeal : .bondTextMuted)
                    .disabled(!isValid)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Title Input
    private var titleInput: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Title")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            TextField("e.g., Call mom, Take vitamins", text: $title)
                .font(.bondBody)
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .frame(height: 56)
                .background(Color.bondInput)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Type Selector
    private var typeSelector: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Repeat")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(RecurrenceType.allCases, id: \.self) { type in
                    Button {
                        haptic(.light)
                        selectedType = type
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: type.icon)
                                .font(.system(size: 20))
                                .foregroundColor(selectedType == type ? .white : .bondAccentTeal)

                            Text(type.displayName)
                                .font(.bondCaption)
                                .foregroundColor(selectedType == type ? .white : .bondTextSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 70)
                        .background(selectedType == type ? Color.bondAccentTeal : Color.bondCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(selectedType == type ? Color.clear : Color.bondBorder, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Interval Picker
    private var intervalPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interval")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            HStack {
                Text("Every")
                    .font(.bondBody)
                    .foregroundColor(.bondTextSecondary)

                Spacer()

                HStack(spacing: 16) {
                    Button {
                        haptic(.light)
                        if interval > 1 { interval -= 1 }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(interval > 1 ? .bondAccentTeal : .bondTextMuted)
                    }
                    .disabled(interval <= 1)

                    Text("\(interval)")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(minWidth: 40)

                    Button {
                        haptic(.light)
                        if interval < 90 { interval += 1 }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(interval < 90 ? .bondAccentTeal : .bondTextMuted)
                    }
                    .disabled(interval >= 90)
                }

                Text(interval == 1 ? "day" : "days")
                    .font(.bondBody)
                    .foregroundColor(.bondTextSecondary)
            }
            .padding(.horizontal, 20)
            .frame(height: 64)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    // MARK: - Weekday Selector
    private var weekdaySelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Days")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            HStack(spacing: 8) {
                ForEach(1...7, id: \.self) { weekday in
                    let isSelected = selectedWeekdays.contains(weekday)
                    Button {
                        haptic(.light)
                        if isSelected {
                            selectedWeekdays.remove(weekday)
                        } else {
                            selectedWeekdays.insert(weekday)
                        }
                    } label: {
                        Text(weekdaySymbol(for: weekday))
                            .font(.bondCaption)
                            .fontWeight(.medium)
                            .foregroundColor(isSelected ? .white : .bondTextSecondary)
                            .frame(width: 40, height: 40)
                            .background(isSelected ? Color.bondAccentTeal : Color.bondCard)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(isSelected ? Color.clear : Color.bondBorder, lineWidth: 1)
                            )
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func weekdaySymbol(for weekday: Int) -> String {
        let symbols = Calendar.current.veryShortWeekdaySymbols
        return symbols[weekday - 1]
    }

    // MARK: - Start Date Picker
    private var startDatePicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(selectedType == .oneTime ? "Date" : "Starting")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            DatePicker(
                selectedType == .oneTime ? "Reminder Date" : "Start Date",
                selection: $startDate,
                in: Date()...,
                displayedComponents: .date
            )
            .datePickerStyle(.compact)
            .labelsHidden()
            .tint(.bondAccentTeal)
            .padding(.horizontal, 20)
            .frame(height: 56)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(selectedType == .oneTime ? Color.bondAccentTeal.opacity(0.3) : Color.bondBorder, lineWidth: 1)
            )
        }
        .animation(.smoothSpring, value: selectedType)
    }

    // MARK: - Note Input
    private var noteInput: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Note (optional)")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            TextField("Add a note...", text: $note)
                .font(.bondBody)
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .frame(height: 56)
                .background(Color.bondInput)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Info Section
    private var infoSection: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bell.fill")
                .foregroundColor(.bondAccentTeal)

            VStack(alignment: .leading, spacing: 4) {
                Text("Notifications")
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text("You'll receive a reminder notification based on your schedule.")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }
        }
        .padding(16)
        .background(Color.bondAccentTeal.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondAccentTeal.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Save
    private func saveReminder() {
        let reminder = CustomReminder(
            title: title.trimmingCharacters(in: .whitespaces),
            note: note.isEmpty ? nil : note.trimmingCharacters(in: .whitespaces),
            recurrenceType: selectedType,
            recurrenceInterval: interval,
            selectedWeekdays: Array(selectedWeekdays),
            startDate: startDate
        )

        modelContext.insert(reminder)
        haptic(.success)
        dismiss()
    }
}

#Preview {
    AddReminderView()
}
