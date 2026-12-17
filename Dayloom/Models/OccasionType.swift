import SwiftUI

enum OccasionType: String, Codable, CaseIterable, Identifiable {
    case birthday, anniversary, event, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .birthday: return "Birthday"
        case .anniversary: return "Anniversary"
        case .event: return "Event"
        case .other: return "Other"
        }
    }

    var symbol: String {
        switch self {
        case .birthday: return "birthday.cake.fill"
        case .anniversary: return "heart.fill"
        case .event: return "party.popper.fill"
        case .other: return "star.fill"
        }
    }

    var emoji: String {
        switch self {
        case .birthday: return "🎂"
        case .anniversary: return "💞"
        case .event: return "🎉"
        case .other: return "⭐️"
        }
    }

    // Colors come from the Stitch "Dayloom" design system (light / dark).
    var accent: Color {
        switch self {
        case .birthday: return Color(light: "BE185D", dark: "F472B6")
        case .anniversary: return Color(light: "BE123C", dark: "FB7185")
        case .event: return Color(light: "1D4ED8", dark: "60A5FA")
        case .other: return Color(light: "B45309", dark: "FBBF24")
        }
    }

    var onAccent: Color {
        switch self {
        case .birthday: return Color(light: "FFFFFF", dark: "500724")
        case .anniversary: return Color(light: "FFFFFF", dark: "4C0519")
        case .event: return Color(light: "FFFFFF", dark: "172554")
        case .other: return Color(light: "FFFFFF", dark: "451A03")
        }
    }

    var container: Color {
        switch self {
        case .birthday: return Color(light: "FCE7F3", dark: "500724")
        case .anniversary: return Color(light: "FFE4E6", dark: "4C0519")
        case .event: return Color(light: "DBEAFE", dark: "172554")
        case .other: return Color(light: "FEF3C7", dark: "451A03")
        }
    }

    var onContainer: Color {
        switch self {
        case .birthday: return Color(light: "831843", dark: "FBCFE8")
        case .anniversary: return Color(light: "881337", dark: "FECDD3")
        case .event: return Color(light: "1E3A8A", dark: "BFDBFE")
        case .other: return Color(light: "78350F", dark: "FDE68A")
        }
    }
}
