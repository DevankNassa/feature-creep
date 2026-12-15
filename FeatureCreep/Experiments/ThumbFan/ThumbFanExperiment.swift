import SwiftUI

// Thumb Fan: a one-handed launcher. Spec: docs/experiments/thumb-fan.md.
// This is the MVP's core question only: does opening apps by counting
// ticks feel faster than tapping icons? The Action button opens it through
// `OpenThumbFanIntent`; a real Control needs a widget extension (AGENTS.md).
extension Experiment {
    @MainActor static let thumbFan = Experiment(
        id: "thumb-fan",
        title: "Thumb Fan",
        summary: "Swipe anywhere with either hand, count haptic ticks, let go to open an app",
        systemImage: "hand.point.up.left.fill"
    ) {
        ThumbFanView()
    }
}

struct ThumbFanView: View {
    @State private var store = FanStore()
    @State private var showingSetup = false

    var body: some View {
        FanView(store: store)
            .preferredColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        showingSetup = true
                    }
                }
            }
            .sheet(isPresented: $showingSetup) {
                FanSettingsView(store: store)
            }
    }
}

#Preview {
    NavigationStack {
        ThumbFanView()
    }
}
