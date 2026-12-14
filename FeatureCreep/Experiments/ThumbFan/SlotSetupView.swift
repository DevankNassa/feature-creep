import SwiftUI

/// Slot list: order is what the ticks count, so reordering matters.
struct SlotSetupView: View {
    @Bindable var store: FanStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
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

                Section {
                    Toggle("Tick on each slot", isOn: $store.ticksOn)
                } footer: {
                    Text("Right hand only for now. Left hand, fan size and the Action button control come later.")
                }

                Section {
                    Button("Reset to the 4 default slots", role: .destructive) {
                        store.resetToDefaults()
                    }
                } footer: {
                    Text("The Camera slot runs a Shortcut named \u{201C}Open Camera\u{201D}. Make it once in Shortcuts: New Shortcut, add Open App, pick Camera.")
                }
            }
            .navigationTitle("Slots")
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
