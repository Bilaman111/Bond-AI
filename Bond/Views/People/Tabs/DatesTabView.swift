//
//  DatesTabView.swift
//  Bond
//
//  Important dates management for a person
//

import SwiftUI
import SwiftData

struct DatesTabView: View {
    @Environment(\.modelContext) private var modelContext
    let person: Person
    let onAddDate: () -> Void
    let onEditDate: (ImportantDate) -> Void

    private var sortedDates: [ImportantDate] {
        person.importantDates.sorted {
            ($0.nextOccurrence ?? .distantFuture) < ($1.nextOccurrence ?? .distantFuture)
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            if person.importantDates.isEmpty {
                emptyState
            } else {
                datesList
            }

            addDateButton
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: - Dates List
    private var datesList: some View {
        VStack(spacing: 12) {
            ForEach(sortedDates) { date in
                DateRowView(
                    date: date,
                    onEdit: { onEditDate(date) },
                    onDelete: { deleteDate(date) }
                )
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "calendar")
                .font(.system(size: 48))
                .foregroundColor(.bondTextMuted)

            VStack(spacing: 8) {
                Text("No important dates")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                Text("Never forget a birthday, anniversary,\nor special occasion")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    // MARK: - Add Date Button
    private var addDateButton: some View {
        Button {
            onAddDate()
        } label: {
            HStack {
                Image(systemName: "plus")
                Text("Add Important Date")
            }
            .font(.bondSubhead)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.bondBorderMedium, style: StrokeStyle(lineWidth: 1, dash: [8]))
            )
        }
        .premiumButton()
    }

    // MARK: - Actions
    private func deleteDate(_ date: ImportantDate) {
        withAnimation(.smoothSpring) {
            modelContext.delete(date)
        }
    }
}

// MARK: - Date Row View
struct DateRowView: View {
    let date: ImportantDate
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            Image(systemName: date.dateType.icon)
                .foregroundColor(date.dateType.color)
                .frame(width: 48, height: 48)
                .background(date.dateType.color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(date.displayTitle)
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text(date.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }

            Spacer()

            // Days until badge
            Text(date.daysUntilText)
                .font(.bondCaption)
                .fontWeight(.medium)
                .foregroundColor(date.dateType.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(date.dateType.color.opacity(0.1))
                .clipShape(Capsule())

            // Menu
            Menu {
                Button {
                    onEdit()
                } label: {
                    Label("Edit", systemImage: "pencil")
                }

                Button(role: .destructive) {
                    haptic(.warning)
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
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        DatesTabView(
            person: Person.preview,
            onAddDate: {},
            onEditDate: { _ in }
        )
    }
}
