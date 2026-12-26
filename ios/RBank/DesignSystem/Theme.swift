import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    // Markenfarben aus dem RBank-Designsystem (Aetheris Finance).
    static let rbankNavy = Color(hex: 0x022448)
    static let rbankNavyLight = Color(hex: 0x1E3A5F)
    static let rbankCyan = Color(hex: 0x5ED8FF)
    static let rbankDeepTeal = Color(hex: 0x006780)
    static let rbankPurple = Color(hex: 0x580091)
    static let rbankGold = Color(hex: 0xD9B56E)

    // Semantische Farben: folgen Light und Dark Mode.
    static let rbankAccent = Color.dynamic(light: 0x0B4C78, dark: 0x6AD8FF)
    static let rbankOnAccent = Color.dynamic(light: 0xFFFFFF, dark: 0x042033)
    static let rbankPositive = Color.dynamic(light: 0x0B6B54, dark: 0x63E2B5)
    static let rbankNegative = Color.dynamic(light: 0xB3261E, dark: 0xFF8A80)

    static let rbankGroupedBackground = Color(uiColor: .systemGroupedBackground)
    static let rbankSurface = Color(uiColor: .secondarySystemGroupedBackground)
    static let rbankElevatedSurface = Color(uiColor: .tertiarySystemGroupedBackground)
    static let rbankLabel = Color(uiColor: .label)
    static let rbankSecondaryLabel = Color(uiColor: .secondaryLabel)
    static let rbankTertiaryLabel = Color(uiColor: .tertiaryLabel)
    static let rbankFill = Color(uiColor: .secondarySystemFill)
    static let rbankSeparator = Color(uiColor: .separator)
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum RBankTone {
    case accent
    case positive
    case warning
    case negative
    case purple
    case neutral

    var foreground: Color {
        switch self {
        case .accent: return .rbankAccent
        case .positive: return .rbankPositive
        case .warning: return .dynamic(light: 0x8A5300, dark: 0xFFC56B)
        case .negative: return .rbankNegative
        case .purple: return .dynamic(light: 0x580091, dark: 0xD6A8FF)
        case .neutral: return .rbankSecondaryLabel
        }
    }

    var background: Color {
        switch self {
        case .accent: return .dynamic(light: 0xE3EDF8, dark: 0x12324A)
        case .positive: return .dynamic(light: 0xE1F4ED, dark: 0x11392E)
        case .warning: return .dynamic(light: 0xFFF1D9, dark: 0x3B2A0E)
        case .negative: return .dynamic(light: 0xFDECEA, dark: 0x3D1715)
        case .purple: return .dynamic(light: 0xF2E2FF, dark: 0x2E1648)
        case .neutral: return .dynamic(light: 0xECEEF0, dark: 0x2C2C2E)
        }
    }
}

enum RBankGradients {
    static let navy = LinearGradient(
        colors: [Color(hex: 0x0A2D50), Color(hex: 0x022448), Color(hex: 0x071A33)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let navyGlow = RadialGradient(
        colors: [Color.rbankCyan.opacity(0.36), Color.clear],
        center: .topTrailing,
        startRadius: 10,
        endRadius: 250
    )

    static let card = LinearGradient(
        colors: [Color(hex: 0x1E3A5F), Color(hex: 0x022448), Color(hex: 0x2A0A4A)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let familyCard = LinearGradient(
        colors: [Color(hex: 0x022448), Color(hex: 0x12436B), Color(hex: 0x2B0B4D)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
