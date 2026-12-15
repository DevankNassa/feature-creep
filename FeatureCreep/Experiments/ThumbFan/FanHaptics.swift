import UIKit

/// One haptic the fan can play. Not every feel is offered for every moment:
/// see the `…Options` lists.
enum FanFeel: String, Codable, CaseIterable, Identifiable {
    case off, selection, light, medium, heavy, soft, rigid, success, warning, error, doubleBuzz

    var id: String { rawValue }

    var label: String {
        switch self {
        case .off: "Off"
        case .selection: "Selection click"
        case .light: "Light tap"
        case .medium: "Medium tap"
        case .heavy: "Heavy tap"
        case .soft: "Soft tap"
        case .rigid: "Firm tap"
        case .success: "Success"
        case .warning: "Warning"
        case .error: "Error"
        case .doubleBuzz: "Soft double buzz"
        }
    }

    static let tickOptions: [FanFeel] = [.off, .selection, .light, .medium, .heavy, .soft, .rigid]
    static let openOptions: [FanFeel] = [.off, .rigid, .heavy, .medium, .light, .soft, .success]
    static let cancelOptions: [FanFeel] = [.off, .doubleBuzz, .soft, .warning, .error]

    var impactStyle: UIImpactFeedbackGenerator.FeedbackStyle? {
        switch self {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        case .soft, .doubleBuzz: .soft
        case .rigid: .rigid
        default: nil
        }
    }

    /// Only taps take a strength; selection and notification haptics are fixed.
    var hasStrength: Bool { impactStyle != nil }
}

/// What the fan plays for each moment, set in the Settings sheet.
struct HapticSettings: Codable, Equatable {
    var tick: FanFeel = .selection
    var tickStrength: Double = 1
    var open: FanFeel = .rigid
    var openStrength: Double = 1
    var cancel: FanFeel = .doubleBuzz
    var cancelStrength: Double = 0.7
}

/// Plays `FanFeel`s, keeping generators warm so ticks land on the touch event.
final class FanHaptics {
    private let selection = UISelectionFeedbackGenerator()
    private let notification = UINotificationFeedbackGenerator()
    private var impacts: [UIImpactFeedbackGenerator.FeedbackStyle: UIImpactFeedbackGenerator] = [:]

    private func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) -> UIImpactFeedbackGenerator {
        if let generator = impacts[style] { return generator }
        let generator = UIImpactFeedbackGenerator(style: style)
        impacts[style] = generator
        return generator
    }

    func prepare(_ settings: HapticSettings) {
        prepare(settings.tick)
        prepare(settings.open)
        prepare(settings.cancel)
    }

    func prepare(_ feel: FanFeel) {
        switch feel {
        case .off: break
        case .selection: selection.prepare()
        case .success, .warning, .error: notification.prepare()
        default:
            if let style = feel.impactStyle { impact(style).prepare() }
        }
    }

    func play(_ feel: FanFeel, strength: Double) {
        let intensity = CGFloat(min(max(strength, 0.1), 1))
        switch feel {
        case .off:
            return
        case .selection:
            selection.selectionChanged()
        case .success:
            notification.notificationOccurred(.success)
        case .warning:
            notification.notificationOccurred(.warning)
        case .error:
            notification.notificationOccurred(.error)
        case .doubleBuzz:
            let generator = impact(.soft)
            generator.impactOccurred(intensity: intensity)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
                generator.impactOccurred(intensity: intensity)
            }
        default:
            if let style = feel.impactStyle {
                impact(style).impactOccurred(intensity: intensity)
            }
        }
        prepare(feel)
    }

    func tick(_ s: HapticSettings) { play(s.tick, strength: s.tickStrength) }
    func open(_ s: HapticSettings) { play(s.open, strength: s.openStrength) }
    func cancel(_ s: HapticSettings) { play(s.cancel, strength: s.cancelStrength) }
}
