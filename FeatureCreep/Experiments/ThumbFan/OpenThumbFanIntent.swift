import AppIntents

/// Opens the app straight to the fan. Assign it to the Action button in
/// Settings → Action Button → Shortcut → Feature Creep → Thumb Fan.
struct OpenThumbFanIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Thumb Fan"
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.open(Experiment.thumbFan.id)
        return .result()
    }
}
