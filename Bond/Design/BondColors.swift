import SwiftUI
import UIKit

// MARK: - Bond Color Palette
extension Color {
    // Primary Colors (same in both modes - brand colors)
    static let bondPrimary = Color(hex: "13ECEC")
    static let bondAccentPurple = Color(hex: "A855F7")
    static let bondAccentCoral = Color(hex: "FB7185")
    static let bondAccentTeal = Color(hex: "14B8A6")
    static let bondAccentBlue = Color(hex: "60A5FA")

    // Background Colors - Adaptive
    static let bondBackground = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "000000")
            : UIColor(hex: "F8F9FA")
    })

    static let bondBackgroundAlt = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "050505")
            : UIColor(hex: "F0F1F3")
    })

    static let bondSurface = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "1A1A1A")
            : UIColor(hex: "FFFFFF")
    })

    static let bondSurfaceSecondary = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "161616")
            : UIColor(hex: "F5F5F7")
    })

    static let bondCard = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "1C1C1E")
            : UIColor(hex: "FFFFFF")
    })

    static let bondCardHighlight = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "252527")
            : UIColor(hex: "F0F0F2")
    })

    static let bondInput = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "1E1E1E")
            : UIColor(hex: "F5F5F7")
    })

    // Text Colors - Adaptive
    static let bondTextPrimary = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor.white
            : UIColor(hex: "1A1A1A")
    })

    static let bondTextSecondary = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "9CA3AF")
            : UIColor(hex: "6B7280")
    })

    static let bondTextMuted = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "6B7280")
            : UIColor(hex: "9CA3AF")
    })

    static let bondTextDisabled = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "4B5563")
            : UIColor(hex: "D1D5DB")
    })

    // Border Colors - Adaptive
    static let bondBorder = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.05)
            : UIColor.black.withAlphaComponent(0.05)
    })

    static let bondBorderLight = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor.black.withAlphaComponent(0.08)
    })

    static let bondBorderMedium = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.20)
            : UIColor.black.withAlphaComponent(0.12)
    })

    // Relationship Type Colors (same in both modes)
    static let bondPartner = Color(hex: "FB7185")
    static let bondFamily = Color(hex: "F97316")
    static let bondFriend = Color(hex: "A855F7")
    static let bondWork = Color(hex: "14B8A6")
    static let bondMentor = Color(hex: "60A5FA")
    static let bondOther = Color(hex: "9CA3AF")

    // Shadow Color - Adaptive
    static let bondShadow = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor.black.withAlphaComponent(0.4)
            : UIColor.black.withAlphaComponent(0.1)
    })

    // Inverted Text (for buttons with colored backgrounds)
    static let bondTextInverted = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor.black
            : UIColor.white
    })

    // Tab Bar background - Adaptive
    static let bondTabBar = Color(UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(hex: "1C1C1E").withAlphaComponent(0.95)
            : UIColor.white.withAlphaComponent(0.95)
    })
}

// MARK: - UIColor Hex Extension
extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            alpha: Double(a) / 255
        )
    }
}

// MARK: - Hex Color Initializer
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Gradients
extension LinearGradient {
    static let bondGradientBorder = LinearGradient(
        colors: [.bondAccentPurple, .bondAccentCoral, .bondPrimary],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let bondGradientPurpleTeal = LinearGradient(
        colors: [.bondAccentPurple, .bondPrimary],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let bondGradientSubtle = LinearGradient(
        colors: [.clear, .bondBorderLight],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let bondGradientCard = LinearGradient(
        colors: [.bondCard, .bondCard.opacity(0.8)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
