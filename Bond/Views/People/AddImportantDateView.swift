//
//  AddImportantDateView.swift
//  Bond
//
//  Form for adding an important date to a person
//

import SwiftUI

struct AddImportantDateView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var celebrationManager: CelebrationManager

    let person: Person

    @State private var selectedType: DateType = .birthday
    @State private var date = Date()
    @State private var customLabel = ""
    @State private var cycleLength = 28

    /// Available date types based on person's gender/relationship
    private var availableDateTypes: [DateType] {
        if person.showMenstrualCycleFeatures {
            return DateType.allCases
        } else {
            return DateType.allCases.filter { $0 != .menstrualCycle }
        }
    }

    private var isValid: Bool {
        if selectedType == .custom {
            return !customLabel.trimmingCharacters(in: .whitespaces).isEmpty
        }
        return true
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Date type selector
                        typeSelector

                        // Date picker
                        datePicker

                        // Custom label (if custom type)
                        if selectedType == .custom {
                            customLabelInput
                        }

                        // Cycle length (if menstrual cycle)
                        if selectedType == .menstrualCycle {
                            cycleLengthPicker
                        }

                        // Info section
                        infoSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 48)
                }
            }
            .navigationTitle("Add Important Date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveDate()
                    }
                    .disabled(!isValid)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Type Selector
    private var typeSelector: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Date Type")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(availableDateTypes, id: \.self) { type in
                    Button {
                        selectedType = type
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: type.icon)
                                .font(.system(size: 24))
                                .foregroundColor(selectedType == type ? .white : type.color)

                            Text(type.displayName)
                                .font(.bondCaption)
                                .foregroundColor(selectedType == type ? .white : .bondTextSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 80)
                        .background(selectedType == type ? type.color : Color.bondCard)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(selectedType == type ? Color.clear : Color.bondBorder, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Date Picker
    private var datePicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(datePickerTitle)
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            DatePicker(
                "Select Date",
                selection: $date,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .tint(.bondPrimary)
            .padding(16)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
        }
    }

    private var datePickerTitle: String {
        switch selectedType {
        case .birthday: return "Birthday"
        case .anniversary: return "Anniversary Date"
        case .custom: return "Date"
        case .menstrualCycle: return "Last Cycle Start"
        }
    }

    // MARK: - Custom Label Input
    private var customLabelInput: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Label")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            TextField("e.g., First date, Graduation", text: $customLabel)
                .font(.bondBody)
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .frame(height: 56)
                .background(Color.bondInput)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Cycle Length Picker
    private var cycleLengthPicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Cycle Length")
                .font(.bondMicro)
                .foregroundColor(.bondTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            HStack {
                Text("\(cycleLength) days")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Spacer()

                Stepper("", value: $cycleLength, in: 21...35)
                    .labelsHidden()
            }
            .padding(.horizontal, 20)
            .frame(height: 56)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )

            Text("Average cycle is 28 days. Adjust based on individual pattern.")
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
        }
    }

    // MARK: - Info Section
    private var infoSection: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bell.fill")
                .foregroundColor(.bondPrimary)

            VStack(alignment: .leading, spacing: 4) {
                Text("Reminders")
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text("You'll receive notifications 7 days, 3 days, 1 day before, and on the day.")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }
        }
        .padding(16)
        .background(Color.bondPrimary.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondPrimary.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Save
    private func saveDate() {
        let importantDate = ImportantDate(
            dateType: selectedType,
            date: date,
            label: selectedType == .custom ? customLabel : nil,
            cycleLength: selectedType == .menstrualCycle ? cycleLength : nil,
            person: person
        )

        modelContext.insert(importantDate)

        // Trigger celebration feedback
        celebrationManager.importantDateAdded()

        // Prompt for notification permission if we haven't asked yet
        // This catches users who completed onboarding before this feature
        Task {
            if DailyNotificationManager.shared.shouldAskForPermission {
                _ = await DailyNotificationManager.shared.requestPermissionAndEnable()
            }
        }

        dismiss()
    }
}

#Preview {
    AddImportantDateView(person: Person.preview)
}
