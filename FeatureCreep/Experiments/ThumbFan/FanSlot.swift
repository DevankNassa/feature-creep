import SwiftUI

/// One app in the fan. iOS gives apps no list of installed apps and can't
/// open another app by bundle ID, so each slot stores a link or the name of
/// one of the user's Shortcuts.
struct FanSlot: Identifiable, Codable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case link, shortcut
        var id: String { rawValue }
        var label: String { self == .link ? "Link" : "Shortcut" }
    }

    var id = UUID()
    var name: String
    var symbol: String
    var color: SlotColor
    var kind: Kind
    /// A URL for `.link`, a Shortcut name for `.shortcut`.
    var target: String

    var url: URL? {
        let value = target.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        switch kind {
        case .link:
            return URL(string: value)
        case .shortcut:
            var parts = URLComponents()
            parts.scheme = "shortcuts"
            parts.host = "run-shortcut"
            parts.queryItems = [URLQueryItem(name: "name", value: value)]
            return parts.url
        }
    }

    var summary: String {
        "\(kind.label) · \(target.isEmpty ? "not set" : target)"
    }
}

enum SlotColor: String, Codable, CaseIterable, Identifiable {
    case orange, green, blue, pink, purple, teal, yellow, red, indigo, gray
    var id: String { rawValue }

    var fill: Color {
        switch self {
        case .orange: .orange
        case .green: .green
        case .blue: .blue
        case .pink: .pink
        case .purple: .purple
        case .teal: .teal
        case .yellow: .yellow
        case .red: .red
        case .indigo: .indigo
        case .gray: .gray
        }
    }

    /// Icon colour on top of `fill`, picked for contrast.
    var onFill: Color {
        switch self {
        case .orange, .green, .teal, .yellow: .black.opacity(0.85)
        default: .white
        }
    }
}

/// Common apps with a known URL scheme, for the slot editor.
struct LinkPreset: Identifiable {
    let name: String
    let symbol: String
    let color: SlotColor
    let link: String
    var id: String { name }

    static let all: [LinkPreset] = [
        .init(name: "Messages", symbol: "message.fill", color: .green, link: "sms:"),
        .init(name: "Maps", symbol: "map.fill", color: .blue, link: "maps://"),
        .init(name: "Music", symbol: "music.note", color: .pink, link: "music://"),
        .init(name: "Phone", symbol: "phone.fill", color: .green, link: "tel:"),
        .init(name: "Mail", symbol: "envelope.fill", color: .blue, link: "mailto:"),
        .init(name: "Podcasts", symbol: "mic.fill", color: .purple, link: "podcasts://"),
        .init(name: "Shortcuts", symbol: "square.2.layers.3d.fill", color: .indigo, link: "shortcuts://"),
        .init(name: "Safari", symbol: "safari.fill", color: .blue, link: "https://www.apple.com"),
    ]
}

/// The slots and settings, saved on the device only.
@Observable
final class FanStore {
    static let minSlots = 2
    static let maxSlots = 6

    var slots: [FanSlot] { didSet { save() } }
    var haptics: HapticSettings { didSet { save() } }
    var direction: SwipeDirection { didSet { save() } }
    /// Travel per slot, in points.
    var spacing: Double { didSet { save() } }

    static let spacingRange: ClosedRange<Double> = 48...120
    static let defaultSpacing: Double = 72

    private static let key = "thumbFan.v1"

    /// `ticksOn` is from the first build (before haptic settings); read only.
    private struct Saved: Codable {
        var slots: [FanSlot]
        var ticksOn: Bool?
        var haptics: HapticSettings?
        var direction: SwipeDirection?
        var spacing: Double?
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(Saved.self, from: data),
           !saved.slots.isEmpty {
            slots = saved.slots
            if let haptics = saved.haptics {
                self.haptics = haptics
            } else {
                var haptics = HapticSettings()
                if saved.ticksOn == false { haptics.tick = .off }
                self.haptics = haptics
            }
            direction = saved.direction ?? .auto
            spacing = saved.spacing ?? Self.defaultSpacing
        } else {
            slots = Self.defaults
            haptics = HapticSettings()
            direction = .auto
            spacing = Self.defaultSpacing
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(Saved(slots: slots, haptics: haptics, direction: direction, spacing: spacing)) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    func resetToDefaults() {
        slots = Self.defaults
        haptics = HapticSettings()
        direction = .auto
        spacing = Self.defaultSpacing
    }

    /// Camera has no public URL scheme, so it runs a Shortcut that the user
    /// makes once: a single "Open App: Camera" action named "Open Camera".
    static let defaults: [FanSlot] = [
        FanSlot(name: "Camera", symbol: "camera.fill", color: .orange, kind: .shortcut, target: "Open Camera"),
        FanSlot(name: "Messages", symbol: "message.fill", color: .green, kind: .link, target: "sms:"),
        FanSlot(name: "Maps", symbol: "map.fill", color: .blue, kind: .link, target: "maps://"),
        FanSlot(name: "Music", symbol: "music.note", color: .pink, kind: .link, target: "music://"),
    ]
}
