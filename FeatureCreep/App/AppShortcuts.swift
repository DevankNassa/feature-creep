import AppIntents

/// App Shortcuts appear in the Shortcuts app, Siri, Spotlight and under
/// Settings → Action Button → Shortcut → Feature Creep, with no setup by the
/// user. iOS allows one provider per app, so every experiment's shortcuts go here.
struct FeatureCreepShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenThumbFanIntent(),
            phrases: [
                "Open Thumb Fan in \(.applicationName)",
                "Thumb Fan in \(.applicationName)",
            ],
            shortTitle: "Thumb Fan",
            systemImageName: "hand.point.up.left.fill"
        )
    }
}
