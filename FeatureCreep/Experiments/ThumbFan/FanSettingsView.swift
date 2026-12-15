import SwiftUI

/// Swipe direction and spacing, slots (order is what the ticks count, so
/// reordering matters) and haptics.
struct FanSettingsView: View {
    @Bindable var store: FanStore
    @Environment(\.dismiss) private var dismiss
    @State private var tester = FanHaptics()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Swipe direction", selection: $store.direction) {
                        ForEach(SwipeDirection.allCases) { direction in
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(direction.label)
                                    if let detail = direction.detail {
                                        Text(detail)
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            } icon: {
                                Image(systemName: direction.symbol)
                            }
                            .tag(direction)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Swipe direction")
                } footer: {
                    Text("Auto works for either hand with nothing to change. Pick a fixed direction if Auto guesses wrong.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Distance per slot")
                            Spacer()
                            Text("\(Int(store.spacing)) pt")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 10) {
                            Text("Short").font(.footnote).foregroundStyle(.secondary)
                            Slider(value: $store.spacing, in: FanStore.spacingRange, step: 4)
                                .accessibilityLabel("Distance per slot")
                                .accessibilityValue("\(Int(store.spacing)) points")
                            Text("Long").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Tick spacing")
                } footer: {
                    Text("How far your thumb moves for each slot. Longer is easier to count without looking.")
                }

                Section {
                    ForEach($store.slots) { $slot in
                        NavigationLink {
                            SlotEditor(slot: $slot)
                        } label: {
                            SlotRow(slot: slot, number: (store.slots.firstIndex(of: slot) ?? 0) + 1)
                        }
                    }
                    .onMove { store.slots.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { offsets in
                        guard store.slots.count - offsets.count >= FanStore.minSlots else { return }
                        store.slots.remove(atOffsets: offsets)
                    }
                    if store.slots.count < FanStore.maxSlots {
                        Button {
                            store.slots.append(FanSlot(name: "New slot", symbol: "app.fill", color: .gray, kind: .link, target: ""))
                        } label: {
                            Label("Add slot", systemImage: "plus")
                        }
                    }
                } header: {
                    Text("Slots")
                } footer: {
                    Text("Order is what the ticks count. Touch and hold a slot to drag it. \(FanStore.minSlots) to \(FanStore.maxSlots) slots.")
                }

                HapticSection(title: "Tick on each slot", options: FanFeel.tickOptions,
                              feel: $store.haptics.tick, strength: $store.haptics.tickStrength,
                              tester: tester,
                              footer: "Plays as your thumb enters each slot while swiping.")
                HapticSection(title: "On open", options: FanFeel.openOptions,
                              feel: $store.haptics.open, strength: $store.haptics.openStrength,
                              tester: tester,
                              footer: "Plays when you let go on a slot.")
                HapticSection(title: "On cancel", options: FanFeel.cancelOptions,
                              feel: $store.haptics.cancel, strength: $store.haptics.cancelStrength,
                              tester: tester,
                              footer: "Plays when you slide back to where you started and let go. No haptics at all? Check Settings → Sounds & Haptics → System Haptics.")

                Section {
                    Button("Reset haptics") {
                        store.haptics = HapticSettings()
                    }
                    Button("Reset everything to defaults", role: .destructive) {
                        store.resetToDefaults()
                    }
                } footer: {
                    Text("The Camera slot runs a Shortcut named \u{201C}Open Camera\u{201D}. Make it once in Shortcuts: New Shortcut, add Open App, pick Camera.\n\nAction button: Settings → Action Button → Shortcut → Feature Creep → Thumb Fan opens straight to the fan.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Picks a haptic for one moment of the fan, with a strength slider for taps
/// and a button to feel it right away.
private struct HapticSection: View {
    let title: String
    let options: [FanFeel]
    @Binding var feel: FanFeel
    @Binding var strength: Double
    let tester: FanHaptics
    let footer: String

    var body: some View {
        Section {
            Picker("Haptic", selection: $feel) {
                ForEach(options) { option in
                    Text(option.label).tag(option)
                }
            }
            .onChange(of: feel) { _, new in
                tester.play(new, strength: strength)
            }
            if feel.hasStrength {
                HStack {
                    Image(systemName: "dial.low")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Slider(value: $strength, in: 0.2...1, step: 0.1, onEditingChanged: { editing in
                        if !editing { tester.play(feel, strength: strength) }
                    })
                    .accessibilityLabel("Strength")
                    .accessibilityValue("\(Int(strength * 100)) percent")
                    Image(systemName: "dial.high")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            if feel != .off {
                Button("Try it") { tester.play(feel, strength: strength) }
            }
        } header: {
            Text(title)
        } footer: {
            Text(footer)
        }
    }
}

private struct SlotRow: View {
    let slot: FanSlot
    let number: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: slot.symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(slot.color.onFill)
                    .frame(width: 38, height: 38)
                    .background(slot.color.fill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                Text("\(number)")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(.black)
                    .frame(width: 20, height: 20)
                    .background(.white, in: Circle())
                    .offset(x: 6, y: 6)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.name).font(.body.weight(.semibold))
                Text(slot.summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Slot \(number), \(slot.name), \(slot.summary)")
    }
}

private struct SlotEditor: View {
    @Binding var slot: FanSlot
    @Environment(\.openURL) private var openURL
    @State private var testResult: String?

    var body: some View {
        Form {
            Section("Look") {
                TextField("Name", text: $slot.name)
                HStack {
                    TextField("SF Symbol name", text: $slot.symbol)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Image(systemName: slot.symbol)
                        .foregroundStyle(slot.color.onFill)
                        .frame(width: 32, height: 32)
                        .background(slot.color.fill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .accessibilityHidden(true)
                }
                Picker("Colour", selection: $slot.color) {
                    ForEach(SlotColor.allCases) { color in
                        Text(color.rawValue.capitalized).tag(color)
                    }
                }
            }

            Section {
                Picker("Open with", selection: $slot.kind) {
                    ForEach(FanSlot.Kind.allCases) { kind in
                        Text(kind.label).tag(kind)
                    }
                }
                .pickerStyle(.segmented)

                switch slot.kind {
                case .link:
                    TextField("Link, for example maps://", text: $slot.target)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Menu("Pick a common app") {
                        ForEach(LinkPreset.all) { preset in
                            Button(preset.name) {
                                slot.name = preset.name
                                slot.symbol = preset.symbol
                                slot.color = preset.color
                                slot.target = preset.link
                            }
                        }
                    }
                case .shortcut:
                    TextField("Shortcut name, for example Open Camera", text: $slot.target)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("Open with")
            } footer: {
                Text(slot.kind == .link
                     ? "Apps can only be opened by a link they support."
                     : "Runs one of your Shortcuts by name. Use one with an Open App action for apps with no link, like Camera. Shortcuts may flash on screen first.")
            }

            Section {
                Button("Test") { test() }
                if let testResult {
                    Text(testResult).foregroundStyle(.secondary)
                }
            } footer: {
                Text("Test now, so a broken link shows up here and not mid-swipe.")
            }
        }
        .navigationTitle(slot.name.isEmpty ? "Slot" : slot.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func test() {
        guard let url = slot.url else {
            testResult = "Nothing to open yet."
            return
        }
        testResult = nil
        openURL(url) { accepted in
            testResult = accepted ? "Opened \(url.absoluteString)" : "iOS couldn't open \(url.absoluteString)."
        }
    }
}
