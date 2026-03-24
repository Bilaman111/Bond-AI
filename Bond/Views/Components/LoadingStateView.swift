//
//  LoadingStateView.swift
//  Bond
//
//  Reusable loading state components for consistent loading indicators
//

import SwiftUI

// MARK: - Loading State View

struct LoadingStateView: View {
    let message: String

    init(_ message: String = "Loading...") {
        self.message = message
    }

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .bondAccentTeal))
                .scaleEffect(1.2)

            Text(message)
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

// MARK: - Loading Overlay

struct LoadingOverlay: View {
    let isLoading: Bool
    let message: String

    init(isLoading: Bool, message: String = "Loading...") {
        self.isLoading = isLoading
        self.message = message
    }

    var body: some View {
        ZStack {
            if isLoading {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .transition(.opacity)

                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)

                    Text(message)
                        .font(.bondSubhead)
                        .foregroundColor(.white)
                }
                .padding(32)
                .background(Color.bondCard)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: .black.opacity(0.3), radius: 20)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.smoothSpring, value: isLoading)
    }
}

// MARK: - Shimmer Loading Effect

struct ShimmerView: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        LinearGradient(
            colors: [
                Color.bondCard.opacity(0.5),
                Color.bondCard.opacity(0.8),
                Color.bondCard.opacity(0.5)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .mask(
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, .white, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .offset(x: phase)
        )
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                phase = UIScreen.main.bounds.width
            }
        }
    }
}

// MARK: - Skeleton Card

struct SkeletonCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Avatar placeholder
            Circle()
                .fill(Color.bondCard)
                .frame(width: 56, height: 56)
                .overlay(ShimmerView())
                .clipShape(Circle())

            // Title placeholder
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.bondCard)
                .frame(width: 120, height: 16)
                .overlay(ShimmerView())
                .clipShape(RoundedRectangle(cornerRadius: 4))

            // Subtitle placeholder
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.bondCard)
                .frame(width: 80, height: 12)
                .overlay(ShimmerView())
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bondCard.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
}

// MARK: - Loading Button Style

struct LoadingButtonStyle: ButtonStyle {
    let isLoading: Bool

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            if isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .black))
                    .scaleEffect(0.8)
            }
            configuration.label
        }
        .opacity(isLoading ? 0.7 : 1)
        .allowsHitTesting(!isLoading)
    }
}

// MARK: - View Extension

extension View {
    func loadingOverlay(isLoading: Bool, message: String = "Loading...") -> some View {
        ZStack {
            self
            LoadingOverlay(isLoading: isLoading, message: message)
        }
    }
}

// MARK: - Premium Loading Components

/// Pulsing dot loader with glow effect
struct PulsingLoader: View {
    @State private var isPulsing = false
    var color: Color = .bondAccentTeal
    var size: CGFloat = 12

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .scaleEffect(isPulsing ? 1.4 : 1)
            .opacity(isPulsing ? 0.5 : 1)
            .shadow(color: color.opacity(isPulsing ? 0.6 : 0.3), radius: isPulsing ? 12 : 6)
            .animation(
                .easeInOut(duration: 0.7).repeatForever(autoreverses: true),
                value: isPulsing
            )
            .onAppear { isPulsing = true }
    }
}

/// Bouncing dots loader - premium animated dots
struct BouncingDotsLoader: View {
    @State private var animating = false
    var color: Color = .bondAccentTeal
    var dotSize: CGFloat = 8

    var body: some View {
        HStack(spacing: dotSize * 0.75) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(color)
                    .frame(width: dotSize, height: dotSize)
                    .offset(y: animating ? -dotSize : 0)
                    .animation(
                        .easeInOut(duration: 0.4)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.15),
                        value: animating
                    )
            }
        }
        .onAppear { animating = true }
    }
}

/// Typing indicator for AI/chat interfaces
struct TypingIndicator: View {
    @State private var dotCount = 0
    var color: Color = .bondAccentTeal

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .scaleEffect(dotCount == index ? 1.3 : 0.8)
                    .opacity(dotCount == index ? 1 : 0.4)
                    .animation(.easeInOut(duration: 0.25), value: dotCount)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.bondCard)
        .clipShape(Capsule())
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { _ in
                dotCount = (dotCount + 1) % 3
            }
        }
    }
}

/// Wave shimmer effect for skeleton loading
struct WaveShimmer: View {
    @State private var phase: CGFloat = -0.2
    var baseColor: Color = .bondCard

    var body: some View {
        GeometryReader { geometry in
            LinearGradient(
                stops: [
                    .init(color: .clear, location: max(0, phase - 0.2)),
                    .init(color: .white.opacity(0.3), location: phase),
                    .init(color: .clear, location: min(1, phase + 0.2))
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    phase = 1.2
                }
            }
        }
    }
}

/// Premium skeleton row for lists
struct SkeletonRow: View {
    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(Color.bondCard)
                .frame(width: 48, height: 48)
                .overlay(WaveShimmer())
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.bondCard)
                    .frame(width: 140, height: 14)
                    .overlay(WaveShimmer())
                    .clipShape(RoundedRectangle(cornerRadius: 4))

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.bondCard)
                    .frame(width: 90, height: 10)
                    .overlay(WaveShimmer())
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }

            Spacer()
        }
        .padding(16)
        .background(Color.bondCard.opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

/// Spinning arc loader
struct SpinningArcLoader: View {
    @State private var rotation: Double = 0
    var color: Color = .bondAccentTeal
    var size: CGFloat = 32
    var lineWidth: CGFloat = 3

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.7)
            .stroke(
                AngularGradient(
                    colors: [color.opacity(0), color],
                    center: .center
                ),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
            )
            .frame(width: size, height: size)
            .rotationEffect(.degrees(rotation))
            .onAppear {
                withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
    }
}

/// Premium loading state with bouncing dots
struct PremiumLoadingState: View {
    let message: String

    init(_ message: String = "Loading...") {
        self.message = message
    }

    var body: some View {
        VStack(spacing: 20) {
            BouncingDotsLoader(dotSize: 10)

            Text(message)
                .font(.bondCaption)
                .foregroundColor(.bondTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

#Preview("Loading Components") {
    ZStack {
        Color.bondBackground.ignoresSafeArea()
        ScrollView {
            VStack(spacing: 32) {
                Text("Premium Loaders")
                    .font(.bondHeadline)
                    .foregroundColor(.white)

                HStack(spacing: 40) {
                    VStack(spacing: 8) {
                        PulsingLoader()
                        Text("Pulsing")
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }

                    VStack(spacing: 8) {
                        BouncingDotsLoader()
                        Text("Bouncing")
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }

                    VStack(spacing: 8) {
                        SpinningArcLoader()
                        Text("Spinning")
                            .font(.bondMicro)
                            .foregroundColor(.bondTextMuted)
                    }
                }

                TypingIndicator()

                PremiumLoadingState("Generating suggestions...")

                SkeletonRow()
                    .padding(.horizontal)

                SkeletonCard()
                    .padding(.horizontal)
            }
            .padding(.vertical, 24)
        }
    }
}
