//
//  ZodiacCompatibilityView.swift
//  Bond
//
//  Zodiac compatibility sheet showing sign match and bond tips
//

import SwiftUI
import SwiftData

struct ZodiacCompatibilityView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var userProfiles: [UserProfile]

    let person: Person

    private var userProfile: UserProfile? {
        userProfiles.first
    }

    private var userSign: ZodiacSign {
        userProfile?.zodiacSign ?? .unknown
    }

    private var personSign: ZodiacSign {
        person.zodiacSign
    }

    private var compatibilityLevel: CompatibilityLevel {
        ZodiacCompatibility.compatibilityLevel(between: userSign, and: personSign)
    }

    private var elementTitle: String {
        ZodiacCompatibility.elementPairingTitle(between: userSign, and: personSign)
    }

    private var description: String {
        ZodiacCompatibility.compatibilityDescription(
            between: userSign,
            and: personSign,
            relationship: person.relationshipType
        )
    }

    private var tips: [String] {
        ZodiacCompatibility.bondTips(
            userSign: userSign,
            personSign: personSign,
            relationship: person.relationshipType
        )
    }

    var body: some View {
        ZStack {
            Color.bondBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    header

                    // Signs comparison
                    signsSection

                    // Element pairing card
                    elementCard

                    // Description
                    descriptionSection

                    // Bond tips
                    tipsSection
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 48)
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Zodiac Match")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.bondTextMuted)
                    .frame(width: 32, height: 32)
                    .background(Color.bondCard)
                    .clipShape(Circle())
            }
        }
    }

    // MARK: - Signs Section

    private var signsSection: some View {
        HStack(spacing: 16) {
            // User's sign
            VStack(spacing: 8) {
                Text(userSign.symbol)
                    .font(.system(size: 48))

                Text(userSign.rawValue)
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text("You")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
            }
            .frame(maxWidth: .infinity)

            // Connection symbol
            VStack(spacing: 4) {
                Text(compatibilityLevel.emoji)
                    .font(.system(size: 24))

                Text("matches")
                    .font(.bondMicro)
                    .foregroundColor(.bondTextMuted)
            }

            // Person's sign
            VStack(spacing: 8) {
                Text(personSign.symbol)
                    .font(.system(size: 48))

                Text(personSign.rawValue)
                    .font(.bondSubhead)
                    .foregroundColor(.white)

                Text(person.name)
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 24)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }

    // MARK: - Element Card

    private var elementCard: some View {
        VStack(spacing: 8) {
            Text(elementTitle)
                .font(.bondSubhead)
                .foregroundColor(.white)

            HStack(spacing: 8) {
                Text("Compatibility")
                    .font(.bondCaption)
                    .foregroundColor(.bondTextMuted)

                Text(compatibilityLevel.rawValue)
                    .font(.bondCaption)
                    .fontWeight(.semibold)
                    .foregroundColor(compatibilityColor)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(compatibilityColor.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(compatibilityColor.opacity(0.3), lineWidth: 1)
        )
    }

    private var compatibilityColor: Color {
        switch compatibilityLevel {
        case .veryHigh: return .bondAccentTeal
        case .high: return .bondAccentBlue
        case .good: return .bondAccentPurple
        case .moderate: return .bondAccentCoral
        }
    }

    // MARK: - Description Section

    private var descriptionSection: some View {
        Text(description)
            .font(.bondBody)
            .foregroundColor(.bondTextSecondary)
            .lineSpacing(4)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
    }

    // MARK: - Tips Section

    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(.bondAccentTeal)

                Text("Nurture Your Bond")
                    .font(.bondLabel)
                    .foregroundColor(.bondTextSecondary)
                    .textCase(.uppercase)
                    .tracking(1.2)
            }

            VStack(spacing: 12) {
                ForEach(Array(tips.enumerated()), id: \.offset) { index, tip in
                    TipRow(tip: tip, index: index)
                }
            }
        }
        .padding(20)
        .background(Color.bondCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.bondBorder, lineWidth: 1)
        )
    }
}

// MARK: - Tip Row

private struct TipRow: View {
    let tip: String
    let index: Int

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18))
                .foregroundColor(.bondAccentTeal)

            Text(tip)
                .font(.bondBody)
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ZodiacCompatibilityView(person: Person.preview)
        .modelContainer(for: [Person.self, UserProfile.self], inMemory: true)
}
