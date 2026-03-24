//
//  EditImportantDateView.swift
//  Bond
//
//  Edit an existing important date
//

import SwiftUI
import SwiftData

struct EditImportantDateView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var date: ImportantDate

    @State private var selectedType: DateType
    @State private var selectedDate: Date
    @State private var customLabel: String
    @State private var cycleLength: Int
    @State private var selectedReminders: Set<Int>

    private let reminderOptions = [0, 1, 3, 7]

    /// Available date types based on person's gender/relationship
    private var availableDateTypes: [DateType] {
        if date.person?.showMenstrualCycleFeatures == true {
            return DateType.allCases
        } else {
            return DateType.allCases.filter { $0 != .menstrualCycle }
        }
    }

    init(date: ImportantDate) {
        self.date = date
        _selectedType = State(initialValue: date.dateType)
        _selectedDate = State(initialValue: date.date)
        _customLabel = State(initialValue: date.label ?? "")
        _cycleLength = State(initialValue: date.cycleLength ?? 28)
        _selectedReminders = State(initialValue: Set(date.reminderOffsets))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bondBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Date type selector
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Type")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                                .textCase(.uppercase)
                                .tracking(1.5)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                ForEach(availableDateTypes, id: \.self) { type in
                                    Button {
                                        selectedType = type
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: type.icon)
                                                .foregroundColor(type.color)
                                            Text(type.displayName)
                                                .font(.bondSubhead)
                                        }
                                        .foregroundColor(selectedType == type ? .black : .bondTextSecondary)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 48)
                                        .background(selectedType == type ? Color.white : Color.bondCard)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(selectedType == type ? Color.clear : Color.bondBorder, lineWidth: 1)
                                        )
                                    }
                                }
                            }
                        }

                        // Custom label (for custom type)
                        if selectedType == .custom {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Label")
                                    .font(.bondMicro)
                                    .foregroundColor(.bondTextMuted)
                                    .textCase(.uppercase)
                                    .tracking(1.5)

                                TextField("e.g., First Date, Graduation", text: $customLabel)
                                    .font(.bondBody)
                                    .foregroundColor(.white)
                                    .padding(16)
                                    .background(Color.bondCard)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.bondBorder, lineWidth: 1)
                                    )
                            }
                        }

                        // Cycle length (for menstrual cycle)
                        if selectedType == .menstrualCycle {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Cycle Length")
                                    .font(.bondMicro)
                                    .foregroundColor(.bondTextMuted)
                                    .textCase(.uppercase)
                                    .tracking(1.5)

                                HStack {
                                    Button {
                                        if cycleLength > 21 {
                                            cycleLength -= 1
                                        }
                                    } label: {
                                        Image(systemName: "minus")
                                            .foregroundColor(.white)
                                            .frame(width: 44, height: 44)
                                            .background(Color.bondCard)
                                            .clipShape(Circle())
                                    }

                                    Text("\(cycleLength) days")
                                        .font(.bondHeadline)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)

                                    Button {
                                        if cycleLength < 35 {
                                            cycleLength += 1
                                        }
                                    } label: {
                                        Image(systemName: "plus")
                                            .foregroundColor(.white)
                                            .frame(width: 44, height: 44)
                                            .background(Color.bondCard)
                                            .clipShape(Circle())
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

                        // Date picker
                        VStack(alignment: .leading, spacing: 12) {
                            Text(selectedType == .menstrualCycle ? "Last Start Date" : "Date")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                                .textCase(.uppercase)
                                .tracking(1.5)

                            DatePicker(
                                "",
                                selection: $selectedDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.graphical)
                            .tint(.bondPrimary)
                            .colorScheme(.dark)
                            .padding(16)
                            .background(Color.bondCard)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.bondBorder, lineWidth: 1)
                            )
                        }

                        // Reminder options
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Remind me")
                                .font(.bondMicro)
                                .foregroundColor(.bondTextMuted)
                                .textCase(.uppercase)
                                .tracking(1.5)

                            HStack(spacing: 8) {
                                ForEach(reminderOptions, id: \.self) { offset in
                                    Button {
                                        if selectedReminders.contains(offset) {
                                            selectedReminders.remove(offset)
                                        } else {
                                            selectedReminders.insert(offset)
                                        }
                                    } label: {
                                        Text(reminderLabel(for: offset))
                                            .font(.bondCaption)
                                            .foregroundColor(selectedReminders.contains(offset) ? .black : .bondTextSecondary)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 12)
                                            .background(selectedReminders.contains(offset) ? Color.white : Color.bondCard)
                                            .clipShape(Capsule())
                                            .overlay(
                                                Capsule()
                                                    .stroke(selectedReminders.contains(offset) ? Color.clear : Color.bondBorder, lineWidth: 1)
                                            )
                                    }
                                }
                            }
                        }
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Edit Date")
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
                        saveDate()
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }

    private func reminderLabel(for offset: Int) -> String {
        switch offset {
        case 0: return "Same day"
        case 1: return "1 day"
        case 3: return "3 days"
        case 7: return "1 week"
        default: return "\(offset) days"
        }
    }

    private func saveDate() {
        date.dateType = selectedType
        date.date = selectedDate
        date.label = selectedType == .custom ? customLabel : nil
        date.cycleLength = selectedType == .menstrualCycle ? cycleLength : nil
        date.reminderOffsets = Array(selectedReminders).sorted(by: >)
        date.updatedAt = Date()

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    EditImportantDateView(date: ImportantDate.preview)
        .modelContainer(for: [Person.self, Memory.self, ImportantDate.self], inMemory: true)
}
