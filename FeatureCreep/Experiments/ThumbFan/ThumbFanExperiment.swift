import SwiftUI

// Thumb Fan: a one-handed launcher. Spec: docs/experiments/thumb-fan.md.
// This is the MVP's core question only: does opening apps by counting
// ticks feel faster than tapping icons? The Action button control needs a
// widget extension target, which comes later (see AGENTS.md, Extensions).
extension Experiment {
    @MainActor static let thumbFan = Experiment(
        id: "thumb-fan",
        title: "Thumb Fan",
        summary: "Sweep from the corner, count haptic ticks, let go to open an app",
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
                    Button("Slots", systemImage: "slider.horizontal.3") {
                        showingSetup = true
                    }
                }
            }
            .sheet(isPresented: $showingSetup) {
                SlotSetupView(store: store)
            }
    }
}

#Preview {
    NavigationStack {
        ThumbFanView()
    }
}
