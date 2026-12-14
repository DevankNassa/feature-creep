import SwiftUI

/// One thing to try. Each experiment lives in its own folder under
/// `Experiments/` and is listed in `Experiment.all`.
struct Experiment: Identifiable {
    let id: String
    let title: String
    let summary: String
    let systemImage: String
    let makeView: @MainActor () -> AnyView

    init<V: View>(
        id: String,
        title: String,
        summary: String,
        systemImage: String,
        @ViewBuilder view: @escaping @MainActor () -> V
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.systemImage = systemImage
        self.makeView = { AnyView(view()) }
    }
}

extension Experiment {
    /// Add new experiments here, newest at the top.
    @MainActor static let all: [Experiment] = [
        .thumbFan,
        .haptics,
    ]
}
