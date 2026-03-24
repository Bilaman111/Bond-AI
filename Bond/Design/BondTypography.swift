import SwiftUI

// MARK: - Bond Premium Typography
// Unicorn-standard typography system for a million-dollar feel

extension Font {
    // Display Fonts - Large, impactful headers
    static let bondHero = Font.system(size: 56, weight: .black, design: .rounded)
    static let bondTitle1 = Font.system(size: 40, weight: .bold, design: .rounded)
    static let bondTitle2 = Font.system(size: 28, weight: .bold, design: .rounded)
    static let bondTitle3 = Font.system(size: 22, weight: .semibold, design: .rounded)

    // Body Fonts - Clean, readable text
    static let bondHeadline = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let bondBody = Font.system(size: 17, weight: .regular, design: .rounded)
    static let bondBodyMedium = Font.system(size: 17, weight: .medium, design: .rounded)
    static let bondSubhead = Font.system(size: 15, weight: .semibold, design: .rounded)
    static let bondCaption = Font.system(size: 13, weight: .medium, design: .rounded)
    static let bondMicro = Font.system(size: 11, weight: .semibold, design: .rounded)

    // Special Fonts
    static let bondLogo = Font.system(size: 32, weight: .bold, design: .rounded)
    static let bondNumber = Font.system(size: 48, weight: .bold, design: .rounded).monospacedDigit()
    static let bondLabel = Font.system(size: 12, weight: .bold, design: .rounded)
}

// MARK: - Text Style Modifiers
struct BondTextStyle: ViewModifier {
    enum Style {
        case hero, title1, title2, title3
        case headline, body, bodyMedium, subhead, caption, micro
        case logo, number, label
    }

    let style: Style
    var color: Color = .bondTextPrimary

    func body(content: Content) -> some View {
        content
            .font(font(for: style))
            .foregroundColor(color)
            .tracking(tracking(for: style))
            .lineSpacing(lineSpacing(for: style))
    }

    private func font(for style: Style) -> Font {
        switch style {
        case .hero: return .bondHero
        case .title1: return .bondTitle1
        case .title2: return .bondTitle2
        case .title3: return .bondTitle3
        case .headline: return .bondHeadline
        case .body: return .bondBody
        case .bodyMedium: return .bondBodyMedium
        case .subhead: return .bondSubhead
        case .caption: return .bondCaption
        case .micro: return .bondMicro
        case .logo: return .bondLogo
        case .number: return .bondNumber
        case .label: return .bondLabel
        }
    }

    private func tracking(for style: Style) -> CGFloat {
        switch style {
        case .hero: return -1.5
        case .title1: return -1.0
        case .title2: return -0.5
        case .title3: return -0.3
        case .headline: return -0.2
        case .micro, .label: return 1.2
        case .caption: return 0.3
        default: return 0
        }
    }

    private func lineSpacing(for style: Style) -> CGFloat {
        switch style {
        case .body, .bodyMedium: return 4
        case .caption: return 2
        default: return 0
        }
    }
}

extension View {
    func bondTextStyle(_ style: BondTextStyle.Style, color: Color = .bondTextPrimary) -> some View {
        modifier(BondTextStyle(style: style, color: color))
    }
}

// MARK: - Label Styles
struct BondCategoryLabel: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .font(.bondMicro)
            .foregroundColor(color)
            .textCase(.uppercase)
            .tracking(1.5)
    }
}

extension View {
    func bondCategoryLabel(color: Color) -> some View {
        modifier(BondCategoryLabel(color: color))
    }
}

// MARK: - Gradient Text Modifier
struct GradientTextModifier: ViewModifier {
    var colors: [Color] = [.bondAccentTeal, .bondAccentCoral]

    func body(content: Content) -> some View {
        content
            .overlay(
                LinearGradient(
                    colors: colors,
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .mask(content)
    }
}

extension View {
    func gradientText(colors: [Color] = [.bondAccentTeal, .bondAccentCoral]) -> some View {
        modifier(GradientTextModifier(colors: colors))
    }
}
