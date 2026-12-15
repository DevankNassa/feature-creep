import Observation

/// The experiment list's navigation path, shared so App Intents (Action
/// button, Siri, Spotlight) can open an experiment directly.
@MainActor
@Observable
final class AppRouter {
    static let shared = AppRouter()

    /// Experiment ids, outermost first.
    var path: [String] = []

    /// Shows one experiment on top of the list, closing whatever was open.
    func open(_ experimentID: String) {
        path = [experimentID]
    }
}
