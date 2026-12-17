import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// User preferences, persisted in UserDefaults.
@MainActor
final class AppSettings: ObservableObject {
    private let defaults: UserDefaults

    @Published var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Keys.onboarded) } }
    @Published var showAge: Bool { didSet { defaults.set(showAge, forKey: Keys.showAge) } }
    @Published var appearance: AppearanceMode { didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) } }
    @Published var defaultHour: Int { didSet { defaults.set(defaultHour, forKey: Keys.hour) } }
    @Published var defaultMinute: Int { didSet { defaults.set(defaultMinute, forKey: Keys.minute) } }
    @Published private var defaultOffsetsByType: [String: [ReminderOffset]] {
        didSet {
            if let data = try? JSONEncoder().encode(defaultOffsetsByType) {
                defaults.set(data, forKey: Keys.offsets)
            }
        }
    }

    private enum Keys {
        static let onboarded = "hasOnboarded"
        static let showAge = "showAge"
        static let appearance = "appearance"
        static let hour = "defaultHour"
        static let minute = "defaultMinute"
        static let offsets = "defaultOffsets"
    }

    static let factoryOffsets: [OccasionType: [ReminderOffset]] = [
        .birthday: [.onTheDay, ReminderOffset(value: 1, unit: .day)],
        .anniversary: [.onTheDay, ReminderOffset(value: 1, unit: .week)],
        .event: [.onTheDay, ReminderOffset(value: 2, unit: .day)],
        .other: [.onTheDay],
    ]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hasOnboarded = defaults.bool(forKey: Keys.onboarded)
        showAge = defaults.object(forKey: Keys.showAge) as? Bool ?? true
        appearance = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        defaultHour = defaults.object(forKey: Keys.hour) as? Int ?? 9
        defaultMinute = defaults.object(forKey: Keys.minute) as? Int ?? 0
        if let data = defaults.data(forKey: Keys.offsets),
           let decoded = try? JSONDecoder().decode([String: [ReminderOffset]].self, from: data) {
            defaultOffsetsByType = decoded
        } else {
            defaultOffsetsByType = [:]
        }
    }

    func defaultOffsets(for type: OccasionType) -> [ReminderOffset] {
        (defaultOffsetsByType[type.rawValue] ?? Self.factoryOffsets[type] ?? [.onTheDay]).tidied
    }

    func setDefaultOffsets(_ offsets: [ReminderOffset], for type: OccasionType) {
        defaultOffsetsByType[type.rawValue] = offsets.tidied
    }

    var defaultTime: Date {
        get {
            Calendar.current.date(bySettingHour: defaultHour, minute: defaultMinute, second: 0, of: .now) ?? .now
        }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            defaultHour = c.hour ?? 9
            defaultMinute = c.minute ?? 0
        }
    }
}
