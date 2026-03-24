//
//  EditReminderView.swift
//  Bond
//
//  Edit or delete a custom recurring reminder
//

import SwiftUI

struct EditReminderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var reminder: CustomReminder

    @State private var title: String
    @State private var note: String
    @State private var selectedType: RecurrenceType
    @State private var interval: Int
    @State private var selectedWeekdays: Set<Int>
    @State private var startDate: Date
    @State private var isActive: Bool
    @State private var showDeleteConfirmation = false

    init(reminder: CustomReminder) {
        self.reminder = reminder
        _title = State(initialValue: reminder.title)
        _note = State(initialValue: reminder.note ?? "")
        _selectedType = State(initialValue: reminder.recurrenceType)
        _interval = State(initialValue: reminder.recurrenceInterval)
        _selectedWeekdays = State(initialValue: Set(reminder.selectedWeekdays))
        _startDate = State(initialValue: reminder.startDate)
        _isActive = State(initialValue: reminder.isActive)
    }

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

                        // Active toggle
                        activeToggle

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

                        // Date picker (for one-time reminders)
                        if selectedType == .oneTime {
                            datePicker
                        }

                        // Optional note
                        noteInput

                        // Mark complete button
                        markCompleteButton

                        // Delete button
                        deleteButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 48)
                }
            }
            .navigationTitle("Edit Reminder")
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
            .alert("Delete Reminder?", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    deleteReminder()
                }
            } message: {
                Text("This reminder will be permanently deleted.")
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

    // MARK: - Active Toggle
    private var activeToggle: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Active")
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text("Receive notifications for this reminder")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }

            Spacer()

            Toggle("", isOn: $isActive)
                .labelsHidden()
                .tint(.bondAccentTeal)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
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

    // MARK: - Date Picker
    private var datePicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Date")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            DatePicker(
                "Reminder Date",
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
                    .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
            )
        }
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

    // MARK: - Mark Complete Button
    private var markCompleteButton: some View {
        Button {
            haptic(.success)
            reminder.markCompleted()
            try? modelContext.save()
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                Text("Mark as Done")
                    .font(.bondSubhead)
            }
            .foregroundColor(.bondAccentTeal)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Color.bondAccentTeal.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondAccentTeal.opacity(0.3), lineWidth: 1)
            )
        }
    }

    // MARK: - Delete Button
    private var deleteButton: some View {
        Button {
            haptic(.warning)
            showDeleteConfirmation = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "trash")
                    .font(.system(size: 18))
                Text("Delete Reminder")
                    .font(.bondSubhead)
            }
            .foregroundColor(.bondAccentCoral)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Color.bondAccentCoral.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondAccentCoral.opacity(0.3), lineWidth: 1)
            )
        }
    }

    // MARK: - Actions
    private func saveReminder() {
        reminder.title = title.trimmingCharacters(in: .whitespaces)
        reminder.note = note.isEmpty ? nil : note.trimmingCharacters(in: .whitespaces)
        reminder.recurrenceType = selectedType
        reminder.recurrenceInterval = interval
        reminder.selectedWeekdays = Array(selectedWeekdays)
        reminder.startDate = startDate
        reminder.isActive = isActive
        reminder.updatedAt = Date()

        try? modelContext.save()
        haptic(.success)
        dismiss()
    }

    private func deleteReminder() {
        modelContext.delete(reminder)
        try? modelContext.save()
        haptic(.success)
        dismiss()
    }
}

#Preview {
    EditReminderView(reminder: CustomReminder.preview)
}
