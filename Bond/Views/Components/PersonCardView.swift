//
//  PersonCardView.swift
//  Bond
//
//  Person card component for grid display
//

import SwiftUI

struct PersonCardView: View {
    let person: Person

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with avatar and zodiac
            HStack(alignment: .top) {
                // Avatar with subtle glow
                PersonAvatar(person: person, size: 72)
                    .shadow(color: person.relationshipType.color.opacity(0.3), radius: 8, x: 0, y: 4)

                Spacer()

                // Zodiac icon with subtle background
                if person.zodiacSign != .unknown {
                    Text(person.zodiacSign.symbol)
                        .font(.system(size: 16))
                        .foregroundColor(.bondTextSecondary)
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.05))
                        .clipShape(Circle())
                }
            }
            .padding(.bottom, 12)

            // Name
            Text(person.name)
                .font(.bondHeadline)
                .foregroundColor(.white)
                .lineLimit(1)

            // Relationship type with subtle styling
            Text(person.relationshipType.displayName)
                .font(.bondMicro)
                .foregroundColor(person.relationshipType.color)
                .textCase(.uppercase)
                .tracking(1)
                .padding(.top, 4)

            Spacer()

            // Upcoming date badge (if any)
            if let nextDate = person.upcomingDate {
                upcomingDateBadge(for: nextDate)
            } else {
                lastContactBadge
            }
        }
        .padding(20)
        .frame(minHeight: 200)
        .background(
            ZStack {
                Color.bondCard

                // Subtle gradient overlay for depth
                LinearGradient(
                    colors: [
                        person.relationshipType.color.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .overlay(
            RoundedRectangle(cornerRadius: 32)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.1), Color.clear, Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.2), radius: 12, x: 0, y: 6)
    }

    private func upcomingDateBadge(for date: ImportantDate) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "calendar")
                .font(.system(size: 12))

            Text(date.daysUntilText)
                .font(.bondCaption)
        }
        .foregroundColor(date.dateType.color)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(date.dateType.color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    private var lastContactBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "clock")
                .font(.system(size: 12))

            Text("Recently")
                .font(.bondCaption)
        }
        .foregroundColor(.bondTextMuted)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

// MARK: - Person Avatar
struct PersonAvatar: View {
    let person: Person
    var size: CGFloat = 56

    private var hasPhoto: Bool {
        person.photoData != nil
    }

    var body: some View {
        Group {
            if let photoData = person.photoData,
               let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                // Initials fallback
                Text(person.initials)
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundColor(person.relationshipType.color)
            }
        }
        .frame(width: size, height: size)
        .background(
            Group {
                if !hasPhoto {
                    LinearGradient(
                        colors: [
                            person.relationshipType.color.opacity(0.2),
                            person.relationshipType.color.opacity(0.1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: size * 0.3))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.3)
                .stroke(hasPhoto ? Color.clear : person.relationshipType.color.opacity(0.2), lineWidth: 1)
        )
    }
}

#Preview {
    PersonCardView(person: Person.preview)
        .frame(width: 180)
        .padding()
        .background(Color.bondBackground)
}
