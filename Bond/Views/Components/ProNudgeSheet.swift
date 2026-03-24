//
//  ProNudgeSheet.swift
//  Bond
//
//  Subtle education sheet for Bond Pro features
//

import SwiftUI

struct ProNudgeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingPaywall = false

    var headline: String = "Love these suggestions?"
    var message: String = "Upgrade to Bond Pro for unlimited people and personalized suggestions for everyone."

    var body: some View {
        VStack(spacing: 24) {
            // Close button
            HStack {
                Spacer()
                Button {
                    haptic(.light)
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
            .padding(.horizontal, 20)
            .padding(.top, 8)

            VStack(spacing: 20) {
                // Icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.bondAccentTeal.opacity(0.25), .bondAccentPurple.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)

                    Image(systemName: "person.3.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.bondAccentTeal, .bondAccentPurple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                }
                .scaleFadeIn(delay: 0.1)

                VStack(spacing: 10) {
                    Text(headline)
                        .font(.bondHeadline)
                        .foregroundColor(.white)

                    Text(message)
                        .font(.bondBody)
                        .foregroundColor(.bondTextMuted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                .scaleFadeIn(delay: 0.15)
                .padding(.horizontal, 8)
            }
            .padding(.horizontal, 24)

            // CTA Button
            Button {
                haptic(.medium)
                showingPaywall = true
            } label: {
                Text("Learn More")
                    .font(.bondSubhead)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
            }
            .premiumButton()
            .scaleFadeIn(delay: 0.2)
            .padding(.horizontal, 24)

            Spacer()
        }
        .background(Color.bondBackground)
        .sheet(isPresented: $showingPaywall) {
            BondPaywallView()
                .presentationCornerRadius(32)
        }
    }
}

#Preview {
    ProNudgeSheet()
        .preferredColorScheme(.dark)
}
