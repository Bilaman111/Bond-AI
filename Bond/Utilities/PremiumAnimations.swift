//
//  PremiumAnimations.swift
//  Bond
//
//  Premium animation utilities for a polished, high-end feel
//

import SwiftUI

// MARK: - Animation Presets
extension Animation {
    /// Smooth spring for general UI interactions
    static let smoothSpring = Animation.spring(response: 0.4, dampingFraction: 0.8, blendDuration: 0)

    /// Bouncy spring for playful interactions
    static let bouncySpring = Animation.spring(response: 0.5, dampingFraction: 0.6, blendDuration: 0)

    /// Snappy spring for quick feedback
    static let snappySpring = Animation.spring(response: 0.3, dampingFraction: 0.7, blendDuration: 0)

    /// Gentle ease for subtle transitions
    static let gentleEase = Animation.easeInOut(duration: 0.35)

    /// Quick ease for micro-interactions
    static let quickEase = Animation.easeOut(duration: 0.2)

    /// Luxurious slow animation for premium feel
    static let luxurious = Animation.easeInOut(duration: 0.6)

    /// Staggered delay helper
    static func staggered(index: Int, total: Int, baseDelay: Double = 0.05) -> Animation {
        .smoothSpring.delay(Double(index) * baseDelay)
    }
}

// MARK: - Premium Button Style
struct PremiumButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    var opacity: CGFloat = 0.9

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .opacity(configuration.isPressed ? opacity : 1.0)
            .animation(.snappySpring, value: configuration.isPressed)
    }
}

// MARK: - Shimmer Effect
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0
    var isActive: Bool = true

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    if isActive {
                        LinearGradient(
                            colors: [
                                .clear,
                                .white.opacity(0.1),
                                .white.opacity(0.2),
                                .white.opacity(0.1),
                                .clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .frame(width: geometry.size.width * 2)
                        .offset(x: -geometry.size.width + (geometry.size.width * 2 * phase))
                        .animation(
                            .linear(duration: 1.5).repeatForever(autoreverses: false),
                            value: phase
                        )
                    }
                }
            )
            .clipped()
            .onAppear {
                if isActive {
                    phase = 1
                }
            }
    }
}

// MARK: - Glow Effect
struct GlowModifier: ViewModifier {
    var color: Color
    var radius: CGFloat
    var isActive: Bool

    @State private var glowOpacity: CGFloat = 0.3

    func body(content: Content) -> some View {
        content
            .shadow(color: isActive ? color.opacity(glowOpacity) : .clear, radius: radius)
            .onAppear {
                if isActive {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                        glowOpacity = 0.6
                    }
                }
            }
    }
}

// MARK: - Slide In Animation
struct SlideInModifier: ViewModifier {
    @State private var isVisible = false
    var edge: Edge
    var delay: Double

    func body(content: Content) -> some View {
        content
            .offset(x: offsetX, y: offsetY)
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(.smoothSpring.delay(delay)) {
                    isVisible = true
                }
            }
    }

    private var offsetX: CGFloat {
        guard !isVisible else { return 0 }
        switch edge {
        case .leading: return -30
        case .trailing: return 30
        default: return 0
        }
    }

    private var offsetY: CGFloat {
        guard !isVisible else { return 0 }
        switch edge {
        case .top: return -30
        case .bottom: return 30
        default: return 0
        }
    }
}

// MARK: - Scale Fade In
struct ScaleFadeModifier: ViewModifier {
    @State private var isVisible = false
    var delay: Double
    var scale: CGFloat

    func body(content: Content) -> some View {
        content
            .scaleEffect(isVisible ? 1 : scale)
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(.smoothSpring.delay(delay)) {
                    isVisible = true
                }
            }
    }
}

// MARK: - Floating Animation
struct FloatingModifier: ViewModifier {
    @State private var isFloating = false
    var amount: CGFloat = 6
    var duration: Double = 2

    func body(content: Content) -> some View {
        content
            .offset(y: isFloating ? -amount : amount)
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                    isFloating = true
                }
            }
    }
}

// MARK: - Pulse Animation
struct PulseModifier: ViewModifier {
    @State private var isPulsing = false
    var scale: CGFloat = 1.05
    var duration: Double = 1.2

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPulsing ? scale : 1.0)
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                    isPulsing = true
                }
            }
    }
}

// MARK: - Gradient Animation
struct AnimatedGradientModifier: ViewModifier {
    @State private var animateGradient = false
    var colors: [Color]

    func body(content: Content) -> some View {
        content
            .background(
                LinearGradient(
                    colors: colors,
                    startPoint: animateGradient ? .topLeading : .bottomLeading,
                    endPoint: animateGradient ? .bottomTrailing : .topTrailing
                )
                .animation(.easeInOut(duration: 3).repeatForever(autoreverses: true), value: animateGradient)
            )
            .onAppear {
                animateGradient = true
            }
    }
}

// MARK: - View Extensions
extension View {
    /// Add shimmer loading effect
    func shimmer(isActive: Bool = true) -> some View {
        modifier(ShimmerModifier(isActive: isActive))
    }

    /// Add glow effect
    func glow(color: Color, radius: CGFloat = 10, isActive: Bool = true) -> some View {
        modifier(GlowModifier(color: color, radius: radius, isActive: isActive))
    }

    /// Slide in from edge
    func slideIn(from edge: Edge = .bottom, delay: Double = 0) -> some View {
        modifier(SlideInModifier(edge: edge, delay: delay))
    }

    /// Scale and fade in
    func scaleFadeIn(delay: Double = 0, scale: CGFloat = 0.8) -> some View {
        modifier(ScaleFadeModifier(delay: delay, scale: scale))
    }

    /// Floating animation
    func floating(amount: CGFloat = 6, duration: Double = 2) -> some View {
        modifier(FloatingModifier(amount: amount, duration: duration))
    }

    /// Pulse animation
    func pulse(scale: CGFloat = 1.05, duration: Double = 1.2) -> some View {
        modifier(PulseModifier(scale: scale, duration: duration))
    }

    /// Premium button press effect
    func premiumButton(scale: CGFloat = 0.96, opacity: CGFloat = 0.9) -> some View {
        buttonStyle(PremiumButtonStyle(scale: scale, opacity: opacity))
    }

    /// Staggered animation helper
    func staggeredAnimation(index: Int, total: Int = 10) -> some View {
        self.scaleFadeIn(delay: Double(index) * 0.05, scale: 0.9)
    }
}

// MARK: - Haptic Feedback
enum HapticType {
    case light
    case medium
    case heavy
    case success
    case warning
    case error
    case selection
}

func haptic(_ type: HapticType) {
    switch type {
    case .light:
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    case .medium:
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    case .heavy:
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    case .success:
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    case .warning:
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    case .error:
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    case .selection:
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// MARK: - Logo View
struct BondLogoView: View {
    var size: CGFloat = 60
    var showText: Bool = true
    var showGlow: Bool = false

    var body: some View {
        VStack(spacing: size * 0.15) {
            // Logo image from assets (interlocking rings)
            Image("BondLogo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size * 0.65)  // Logo is wider than tall
                .shadow(color: showGlow ? .bondAccentTeal.opacity(0.3) : .clear, radius: 15, x: 0, y: 0)
                .shadow(color: showGlow ? .bondAccentCoral.opacity(0.2) : .clear, radius: 20, x: 0, y: 5)

            if showText {
                Text("bond.")
                    .font(.system(size: size * 0.35, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .tracking(-0.5)
            }
        }
    }
}

// MARK: - Compact Logo (Icon Only)
struct BondLogoIcon: View {
    var size: CGFloat = 40

    var body: some View {
        Image("BondLogo")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size * 0.65)  // Logo is wider than tall
    }
}

// MARK: - Animated Logo
struct AnimatedBondLogo: View {
    var size: CGFloat = 80
    var showText: Bool = true
    @State private var isAnimating = false
    @State private var showTextState = false
    @State private var glowOpacity: CGFloat = 0

    var body: some View {
        VStack(spacing: size * 0.15) {
            // Animated logo image (interlocking rings)
            Image("BondLogo")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size * 0.65)
                .scaleEffect(isAnimating ? 1 : 0.5)
                .opacity(isAnimating ? 1 : 0)
                .shadow(color: .bondAccentTeal.opacity(glowOpacity * 0.4), radius: 20, x: 0, y: 0)
                .shadow(color: .bondAccentCoral.opacity(glowOpacity * 0.3), radius: 25, x: 0, y: 8)

            if showText {
                Text("bond.")
                    .font(.system(size: size * 0.35, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .tracking(-0.5)
                    .opacity(showTextState ? 1 : 0)
                    .offset(y: showTextState ? 0 : 15)
            }
        }
        .onAppear {
            withAnimation(.smoothSpring.delay(0.1)) {
                isAnimating = true
            }
            withAnimation(.smoothSpring.delay(0.3)) {
                showTextState = true
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true).delay(0.5)) {
                glowOpacity = 1
            }
        }
    }
}

// MARK: - Premium Card Style
struct PremiumCardModifier: ViewModifier {
    var isPressed: Bool = false

    func body(content: Content) -> some View {
        content
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.1), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
            .scaleEffect(isPressed ? 0.98 : 1.0)
            .animation(.snappySpring, value: isPressed)
    }
}

extension View {
    func premiumCard(isPressed: Bool = false) -> some View {
        modifier(PremiumCardModifier(isPressed: isPressed))
    }
}

// MARK: - Unicorn Rainbow Border
struct RainbowBorderModifier: ViewModifier {
    @State private var rotation: Double = 0
    var cornerRadius: CGFloat
    var lineWidth: CGFloat
    var isActive: Bool

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        AngularGradient(
                            colors: [
                                .bondAccentPurple,
                                .bondAccentCoral,
                                .bondAccentTeal,
                                .bondPrimary,
                                .bondAccentPurple
                            ],
                            center: .center,
                            startAngle: .degrees(rotation),
                            endAngle: .degrees(rotation + 360)
                        ),
                        lineWidth: lineWidth
                    )
                    .opacity(isActive ? 1 : 0)
            )
            .onAppear {
                if isActive {
                    withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                        rotation = 360
                    }
                }
            }
    }
}

// MARK: - Sparkle Effect
struct SparkleModifier: ViewModifier {
    @State private var sparkles: [Sparkle] = []
    var isActive: Bool

    struct Sparkle: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var scale: CGFloat
        var opacity: Double
    }

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    ZStack {
                        ForEach(sparkles) { sparkle in
                            Image(systemName: "sparkle")
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                                .scaleEffect(sparkle.scale)
                                .opacity(sparkle.opacity)
                                .position(x: sparkle.x, y: sparkle.y)
                        }
                    }
                    .onAppear {
                        if isActive {
                            startSparkles(in: geometry.size)
                        }
                    }
                }
            )
    }

    private func startSparkles(in size: CGSize) {
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            let newSparkle = Sparkle(
                x: CGFloat.random(in: 0...size.width),
                y: CGFloat.random(in: 0...size.height),
                scale: CGFloat.random(in: 0.5...1.5),
                opacity: 1
            )
            sparkles.append(newSparkle)

            // Remove after animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                sparkles.removeAll { $0.id == newSparkle.id }
            }
        }
    }
}

// MARK: - Breathing Glow
struct BreathingGlowModifier: ViewModifier {
    @State private var isGlowing = false
    var color: Color
    var intensity: CGFloat

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(isGlowing ? intensity : intensity * 0.3), radius: isGlowing ? 20 : 10)
            .shadow(color: color.opacity(isGlowing ? intensity * 0.5 : intensity * 0.2), radius: isGlowing ? 40 : 20)
            .onAppear {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    isGlowing = true
                }
            }
    }
}

// MARK: - 3D Rotation Effect
struct ParallaxModifier: ViewModifier {
    @State private var rotationX: Double = 0
    @State private var rotationY: Double = 0

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(
                .degrees(rotationX),
                axis: (x: 1, y: 0, z: 0)
            )
            .rotation3DEffect(
                .degrees(rotationY),
                axis: (x: 0, y: 1, z: 0)
            )
            .gesture(
                DragGesture()
                    .onChanged { value in
                        rotationY = Double(value.translation.width / 20)
                        rotationX = Double(-value.translation.height / 20)
                    }
                    .onEnded { _ in
                        withAnimation(.smoothSpring) {
                            rotationX = 0
                            rotationY = 0
                        }
                    }
            )
    }
}

// MARK: - Confetti Burst
struct ConfettiModifier: ViewModifier {
    @Binding var isActive: Bool
    @State private var particles: [ConfettiParticle] = []

    struct ConfettiParticle: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var rotation: Double
        var scale: CGFloat
        var color: Color
    }

    private let colors: [Color] = [.bondAccentPurple, .bondAccentCoral, .bondAccentTeal, .bondPrimary, .white]

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    ZStack {
                        ForEach(particles) { particle in
                            Circle()
                                .fill(particle.color)
                                .frame(width: 8, height: 8)
                                .scaleEffect(particle.scale)
                                .rotationEffect(.degrees(particle.rotation))
                                .position(x: particle.x, y: particle.y)
                        }
                    }
                    .onChange(of: isActive) { _, newValue in
                        if newValue {
                            burstConfetti(in: geometry.size)
                        }
                    }
                }
            )
    }

    private func burstConfetti(in size: CGSize) {
        let centerX = size.width / 2
        let centerY = size.height / 2

        for _ in 0..<30 {
            let particle = ConfettiParticle(
                x: centerX,
                y: centerY,
                rotation: Double.random(in: 0...360),
                scale: CGFloat.random(in: 0.5...1.5),
                color: colors.randomElement() ?? .white
            )
            particles.append(particle)

            // Animate outward
            withAnimation(.easeOut(duration: 1)) {
                if let index = particles.firstIndex(where: { $0.id == particle.id }) {
                    particles[index].x = CGFloat.random(in: 0...size.width)
                    particles[index].y = CGFloat.random(in: 0...size.height)
                    particles[index].rotation = Double.random(in: 0...720)
                }
            }

            // Remove after animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                particles.removeAll { $0.id == particle.id }
                if particles.isEmpty {
                    isActive = false
                }
            }
        }
    }
}

// MARK: - Morphing Shape
struct MorphingCircleModifier: ViewModifier {
    @State private var morphPhase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .clipShape(MorphingCircle(phase: morphPhase))
            .onAppear {
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                    morphPhase = 1
                }
            }
    }
}

struct MorphingCircle: Shape {
    var phase: CGFloat

    var animatableData: CGFloat {
        get { phase }
        set { phase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2

        var path = Path()

        for i in 0..<360 {
            let angle = Double(i) * .pi / 180
            let wobble = sin(Double(i) * 6 * .pi / 180 + Double(phase) * .pi * 2) * 5
            let r = radius + CGFloat(wobble)

            let x = center.x + r * CGFloat(cos(angle))
            let y = center.y + r * CGFloat(sin(angle))

            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }

        path.closeSubpath()
        return path
    }
}

// MARK: - View Extensions for New Animations
extension View {
    /// Animated rainbow border
    func rainbowBorder(cornerRadius: CGFloat = 16, lineWidth: CGFloat = 2, isActive: Bool = true) -> some View {
        modifier(RainbowBorderModifier(cornerRadius: cornerRadius, lineWidth: lineWidth, isActive: isActive))
    }

    /// Breathing glow effect
    func breathingGlow(color: Color = .bondPrimary, intensity: CGFloat = 0.5) -> some View {
        modifier(BreathingGlowModifier(color: color, intensity: intensity))
    }

    /// 3D parallax on drag
    func parallax3D() -> some View {
        modifier(ParallaxModifier())
    }

    /// Confetti burst effect
    func confetti(isActive: Binding<Bool>) -> some View {
        modifier(ConfettiModifier(isActive: isActive))
    }

    /// Morphing circle clip
    func morphingCircle() -> some View {
        modifier(MorphingCircleModifier())
    }

    /// Universal haptic tap modifier - adds haptic feedback to any tappable view
    func hapticTap(_ type: HapticType = .light, action: @escaping () -> Void = {}) -> some View {
        self.simultaneousGesture(
            TapGesture().onEnded { _ in
                haptic(type)
                action()
            }
        )
    }

    /// Premium page transition for navigation
    func premiumPageTransition() -> some View {
        self
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
    }

    /// Tab switch transition with subtle scale
    func tabTransition() -> some View {
        self
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    /// Appear animation for content entering view
    func appearAnimation(delay: Double = 0) -> some View {
        modifier(AppearAnimationModifier(delay: delay))
    }
}

// MARK: - Appear Animation Modifier
struct AppearAnimationModifier: ViewModifier {
    let delay: Double
    @State private var appeared = false

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 10)
            .onAppear {
                withAnimation(.smoothSpring.delay(delay)) {
                    appeared = true
                }
            }
    }
}

// MARK: - Bouncy Sheet Presentation
extension View {
    /// Bouncy sheet with premium feel
    func bouncySheet<Content: View>(
        isPresented: Binding<Bool>,
        detents: Set<PresentationDetent> = [.medium, .large],
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        self.sheet(isPresented: isPresented) {
            BouncySheetContent {
                content()
            }
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(32)
            .presentationBackground(.ultraThinMaterial)
        }
    }

    /// Bouncy full screen cover with premium feel
    func bouncyFullScreenCover<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        self.fullScreenCover(isPresented: isPresented) {
            BouncySheetContent {
                content()
            }
        }
    }
}

/// Wrapper that adds entrance animation to sheet content
struct BouncySheetContent<Content: View>: View {
    let content: Content
    @State private var appeared = false

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .scaleEffect(appeared ? 1 : 0.95)
            .opacity(appeared ? 1 : 0)
            .onAppear {
                withAnimation(.bouncySpring) {
                    appeared = true
                }
            }
    }
}

// MARK: - Premium Gradient Text
struct GradientText: View {
    let text: String
    let colors: [Color]
    let font: Font

    init(_ text: String, colors: [Color] = [.bondAccentPurple, .bondAccentCoral], font: Font = .bondHeadline) {
        self.text = text
        self.colors = colors
        self.font = font
    }

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(
                LinearGradient(
                    colors: colors,
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
    }
}

// MARK: - Animated Counter
struct AnimatedCounter: View {
    let value: Int
    let font: Font
    let color: Color

    @State private var displayedValue: Int = 0

    var body: some View {
        Text("\(displayedValue)")
            .font(font)
            .foregroundColor(color)
            .monospacedDigit()
            .contentTransition(.numericText())
            .onAppear {
                withAnimation(.easeOut(duration: 1)) {
                    displayedValue = value
                }
            }
            .onChange(of: value) { _, newValue in
                withAnimation(.easeOut(duration: 0.5)) {
                    displayedValue = newValue
                }
            }
    }
}

// MARK: - Loading Dots
struct LoadingDots: View {
    @State private var dotCount = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.bondTextMuted)
                    .frame(width: 6, height: 6)
                    .scaleEffect(dotCount == index ? 1.3 : 1)
                    .opacity(dotCount == index ? 1 : 0.5)
            }
        }
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { _ in
                withAnimation(.easeInOut(duration: 0.2)) {
                    dotCount = (dotCount + 1) % 3
                }
            }
        }
    }
}

// MARK: - Success Checkmark Animation
struct AnimatedCheckmark: View {
    @State private var isVisible = false
    @State private var scale: CGFloat = 0.5
    var color: Color = .bondAccentTeal
    var size: CGFloat = 60

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.15))
                .frame(width: size, height: size)
                .scaleEffect(isVisible ? 1 : 0)

            Image(systemName: "checkmark")
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundColor(color)
                .scaleEffect(scale)
                .opacity(isVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6).delay(0.1)) {
                isVisible = true
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5).delay(0.2)) {
                scale = 1
            }
        }
    }
}

#Preview("Animated Logo") {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        AnimatedBondLogo(size: 120)
    }
}

#Preview("Logo") {
    ZStack {
        Color.bondBackground
            .ignoresSafeArea()

        VStack(spacing: 40) {
            BondLogoView(size: 80, showGlow: true)
            BondLogoIcon(size: 48)
        }
    }
}
