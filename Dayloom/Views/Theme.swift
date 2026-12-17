import SwiftUI
import UIKit

extension Color {
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: 1
        )
    }

    /// A color that follows the system light / dark appearance.
    init(light: String, dark: String) {
        self.init(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            var value: UInt64 = 0
            Scanner(string: hex).scanHexInt64(&value)
            return UIColor(
                red: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

/// Dayloom design tokens (from the Stitch design system).
enum Theme {
    static let primary = Color(light: "00236F", dark: "B6C4FF")
    static let onPrimary = Color(light: "FFFFFF", dark: "05297A")
    static let secondaryContainer = Color(light: "FEBE5A", dark: "986500")
    static let background = Color(light: "F9F9FF", dark: "0E131F")
    static let card = Color(light: "FFFFFF", dark: "090E19")
    static let container = Color(light: "E9EDFE", dark: "1A202B")
    static let containerLow = Color(light: "F1F3FF", dark: "161B27")
    static let onSurface = Color(light: "161B27", dark: "DEE2F3")
    static let onSurfaceVariant = Color(light: "444651", dark: "C5C5D3")
    static let outline = Color(light: "C5C5D3", dark: "444651")
    static let error = Color(light: "BA1A1A", dark: "FFB4AB")

    static let pageMargin: CGFloat = 16
    static let cardRadius: CGFloat = 24

    /// Soft ambient backdrop used behind every screen.
    static var backdrop: some View {
        ZStack {
            background
            LinearGradient(
                colors: [secondaryContainer.opacity(0.28), .clear, Color(light: "DBEAFE", dark: "172554").opacity(0.45)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

struct CardBackground: ViewModifier {
    var tint: Color? = nil

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                            .fill(tint ?? Theme.card.opacity(0.55))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .strokeBorder(Theme.outline.opacity(0.35), lineWidth: 1)
            )
    }
}

extension View {
    func card(tint: Color? = nil) -> some View { modifier(CardBackground(tint: tint)) }
}

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(0.8)
            .foregroundStyle(Theme.onSurfaceVariant)
            .accessibilityAddTraits(.isHeader)
    }
}
