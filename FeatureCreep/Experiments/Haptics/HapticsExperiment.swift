import SwiftUI
import UIKit

// First experiment: needs no permission, so it proves the build pipeline
// end to end before anything that asks for access.
extension Experiment {
    @MainActor static let haptics = Experiment(
        id: "haptics",
        title: "Haptics",
        summary: "Every built-in haptic, one tap each",
        systemImage: "iphone.radiowaves.left.and.right"
    ) {
        HapticsView()
    }
}

struct HapticsView: View {
    var body: some View {
        List {
            Section("Impact") {
                ForEach(Impact.allCases) { impact in
                    Button(impact.rawValue.capitalized) {
                        let generator = UIImpactFeedbackGenerator(style: impact.style)
                        generator.prepare()
                        generator.impactOccurred()
                    }
                }
            }
            Section("Notification") {
                Button("Success") { notify(.success) }
                Button("Warning") { notify(.warning) }
                Button("Error") { notify(.error) }
            }
            Section("Selection") {
                Button("Selection changed") {
                    UISelectionFeedbackGenerator().selectionChanged()
                }
            }
        }
    }

    private func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}

private enum Impact: String, CaseIterable, Identifiable {
    case light, medium, heavy, soft, rigid

    var id: String { rawValue }

    var style: UIImpactFeedbackGenerator.FeedbackStyle {
        switch self {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        case .soft: .soft
        case .rigid: .rigid
        }
    }
}
