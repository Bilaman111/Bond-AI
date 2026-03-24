import SwiftUI

// MARK: - Design Tokens
struct BondDesign {
    // Corner Radius
    struct CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 40
    }

    // Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 32
    }

    // Sizes
    struct Size {
        static let avatarSmall: CGFloat = 40
        static let avatarMedium: CGFloat = 56
        static let avatarLarge: CGFloat = 80
        static let avatarXL: CGFloat = 112

        static let iconButtonSmall: CGFloat = 40
        static let iconButtonMedium: CGFloat = 48
        static let iconButtonLarge: CGFloat = 56

        static let buttonHeight: CGFloat = 56
        static let inputHeight: CGFloat = 56
        static let chipHeight: CGFloat = 36

        static let bottomNavHeight: CGFloat = 72
    }
}

// MARK: - Button Styles
struct BondPrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bondSubhead)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: BondDesign.Size.buttonHeight)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: BondDesign.Size.buttonHeight / 2)
                        .fill(LinearGradient.bondGradientBorder)
                        .padding(1)
                    RoundedRectangle(cornerRadius: BondDesign.Size.buttonHeight / 2 - 1)
                        .fill(Color.bondBackground)
                        .padding(2)
                }
            )
            .opacity(isEnabled ? 1 : 0.5)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct BondSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bondSubhead)
            .foregroundColor(.bondTextPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: BondDesign.Size.buttonHeight)
            .background(
                RoundedRectangle(cornerRadius: BondDesign.Size.buttonHeight / 2)
                    .stroke(Color.bondBorderMedium, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct BondIconButtonStyle: ButtonStyle {
    var size: CGFloat = BondDesign.Size.iconButtonMedium
    var isActive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size / 2)
                    .fill(isActive ? Color.bondTextPrimary : Color.bondCard)
            )
            .foregroundColor(isActive ? .bondTextInverted : .bondTextSecondary)
            .overlay(
                RoundedRectangle(cornerRadius: size / 2)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Chip/Filter Style
struct BondChipStyle: ButtonStyle {
    var isSelected: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bondCaption)
            .textCase(.uppercase)
            .tracking(0.5)
            .foregroundColor(isSelected ? .bondTextInverted : .bondTextSecondary)
            .padding(.horizontal, 20)
            .frame(height: BondDesign.Size.chipHeight)
            .background(
                Capsule()
                    .fill(isSelected ? Color.bondTextPrimary : Color.bondCard)
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : Color.bondBorder, lineWidth: 1)
            )
            .shadow(color: isSelected ? .bondTextPrimary.opacity(0.1) : .clear, radius: 10)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Card Styles
struct BondCardModifier: ViewModifier {
    var cornerRadius: CGFloat = BondDesign.CornerRadius.xxl
    var padding: CGFloat = BondDesign.Spacing.xl

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.bondSurface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
    }
}

struct BondPersonCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(BondDesign.Spacing.xl)
            .background(Color.bondCard)
            .clipShape(RoundedRectangle(cornerRadius: BondDesign.CornerRadius.xxl))
            .overlay(
                RoundedRectangle(cornerRadius: BondDesign.CornerRadius.xxl)
                    .stroke(Color.bondBorder, lineWidth: 1)
            )
    }
}

extension View {
    func bondCard(cornerRadius: CGFloat = BondDesign.CornerRadius.xxl, padding: CGFloat = BondDesign.Spacing.xl) -> some View {
        modifier(BondCardModifier(cornerRadius: cornerRadius, padding: padding))
    }

    func bondPersonCard() -> some View {
        modifier(BondPersonCardModifier())
    }
}

// MARK: - Input Field Style
struct BondInputStyle: ViewModifier {
    var isFocused: Bool = false

    func body(content: Content) -> some View {
        content
            .font(.bondBody)
            .foregroundColor(.bondTextPrimary)
            .padding(.horizontal, BondDesign.Spacing.xl)
            .frame(height: BondDesign.Size.inputHeight)
            .background(Color.bondInput)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(isFocused ? Color.bondPrimary.opacity(0.5) : Color.clear, lineWidth: 1)
            )
    }
}

extension View {
    func bondInputStyle(isFocused: Bool = false) -> some View {
        modifier(BondInputStyle(isFocused: isFocused))
    }
}

// MARK: - Glass Effect
struct GlassBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.6))
    }
}

extension View {
    func glassBackground() -> some View {
        modifier(GlassBackground())
    }
}

// MARK: - Shadow Styles
extension View {
    func bondCardShadow() -> some View {
        shadow(color: .black.opacity(0.5), radius: 20, x: 0, y: 10)
    }

    func bondGlowShadow(color: Color = .white) -> some View {
        shadow(color: color.opacity(0.2), radius: 20, x: 0, y: 0)
    }

    func bondPrimaryShadow() -> some View {
        shadow(color: .bondPrimary.opacity(0.3), radius: 15, x: 0, y: 0)
    }
}
