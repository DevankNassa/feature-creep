import SwiftUI
import UIKit

/// The fan itself: sweep from the bottom-right corner, one haptic tick per
/// slot entered, lift to open the slot under the thumb.
struct FanView: View {
    let store: FanStore

    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var haptics = FanHaptics()
    @State private var active = false
    @State private var selected: Int?
    @State private var ticks = 0
    @State private var thumb: CGPoint = .zero
    @State private var phase: Phase = .idle

    enum Phase: Equatable {
        case idle
        case opened(String)
        case cancelled
        case failed(String)
    }

    var body: some View {
        GeometryReader { geo in
            let layout = FanLayout(size: geo.size, count: store.slots.count)
            ZStack(alignment: .topLeading) {
                readout
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)

                rail(layout)
                slots(layout)

                if let i = selected, store.slots.indices.contains(i) {
                    Text(store.slots[i].name)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .frame(height: 34)
                        .fanGlass(Capsule())
                        .position(layout.labelPoint(ofSlot: i))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }

                if active {
                    Circle()
                        .fill(.white.opacity(0.22))
                        .overlay(Circle().stroke(.white.opacity(0.85), lineWidth: 2))
                        .shadow(color: .white.opacity(0.35), radius: 15)
                        .frame(width: 60, height: 60)
                        .position(thumb)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(drag(layout))
        }
        .background(Color(white: 0.03))
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: Readout

    @ViewBuilder
    private var readout: some View {
        let current = selected.flatMap { store.slots.indices.contains($0) ? store.slots[$0] : nil }
        VStack(alignment: .leading, spacing: 12) {
            if active, let slot = current, let i = selected {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(i + 1)")
                        .font(.system(size: 112, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(slot.color.fill)
                        .contentTransition(.numericText())
                    Text(i == 0 ? "tick" : "ticks")
                        .font(.title2.weight(.semibold))
                }
                dots(filled: i + 1, color: slot.color.fill)
                caption("Let go to open \(slot.name)",
                        "\(ticks) \(ticks == 1 ? "tick" : "ticks") felt on the way. The slot under your thumb wins.")
            } else if active {
                bigWord("0 ticks", .primary)
                dots(filled: 0, color: .white)
                caption("Sweep anywhere: left is slot 1, up is the last", "Letting go here cancels.")
            } else {
                switch phase {
                case .idle:
                    bigWord("Sweep", .primary)
                    caption("Start at the bottom-right corner", "The whole screen works: the direction from the corner picks the slot. Count the ticks, let go to open.")
                case .opened(let name):
                    bigWord("Opened", .primary)
                    caption("Opening \(name)", "Sweep again any time.")
                case .cancelled:
                    bigWord("Cancel", Color(red: 1, green: 0.41, blue: 0.38))
                    caption("Nothing opens", "Slide back to the corner and let go to cancel.")
                case .failed(let name):
                    bigWord("Didn't open", Color(red: 1, green: 0.41, blue: 0.38))
                    caption("\(name) couldn't be opened", "Check its link or Shortcut name in Settings.")
                }
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: selected)
        .accessibilityElement(children: .combine)
    }

    private func bigWord(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 64, weight: .heavy, design: .rounded))
            .foregroundStyle(color)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
    }

    private func caption(_ line: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(line).font(.title3.weight(.semibold))
            Text(sub).font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private func dots(filled: Int, color: Color) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<store.slots.count, id: \.self) { k in
                Circle()
                    .fill(k < filled ? color : .white.opacity(0.18))
                    .frame(width: 10, height: 10)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Fan drawing

    private func rail(_ layout: FanLayout) -> some View {
        let deadActive = active && selected == nil
        return ZStack {
            // Each slot's wedge runs out to the screen edge: the whole screen
            // is active, so the thumb doesn't need to find the arc.
            if let i = selected, store.slots.indices.contains(i) {
                wedge(layout, from: layout.span * Double(i), to: layout.span * Double(i + 1))
                    .fill(store.slots[i].color.fill.opacity(0.14))
            }
            ForEach(1..<max(store.slots.count, 1), id: \.self) { k in
                Path { p in
                    p.move(to: layout.point(radius: layout.deadZone, degrees: layout.span * Double(k)))
                    p.addLine(to: layout.point(radius: layout.reach, degrees: layout.span * Double(k)))
                }
                .stroke(.white.opacity(0.07), lineWidth: 1)
            }
            arc(layout, radius: layout.radius, from: 0, to: 90)
                .stroke(.white.opacity(0.07), lineWidth: 92)
            arc(layout, radius: layout.radius + 46, from: 0, to: 90)
                .stroke(.white.opacity(0.12), lineWidth: 1)
            arc(layout, radius: layout.radius - 46, from: 0, to: 90)
                .stroke(.white.opacity(0.12), lineWidth: 1)
            if let i = selected, store.slots.indices.contains(i) {
                arc(layout, radius: layout.radius,
                    from: layout.span * Double(i) + 1, to: layout.span * Double(i + 1) - 1)
                    .stroke(store.slots[i].color.fill.opacity(0.3), lineWidth: 92)
            }
            Path { p in
                p.move(to: layout.corner)
                p.addArc(center: layout.corner, radius: layout.deadZone,
                         startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
                p.closeSubpath()
            }
            .fill(deadActive ? Color.red.opacity(0.22) : .white.opacity(0.06))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Angles as in `FanLayout`: 0° along the bottom edge, 90° straight up.
    private func arc(_ layout: FanLayout, radius: CGFloat, from: Double, to: Double) -> Path {
        Path { p in
            p.addArc(center: layout.corner, radius: radius,
                     startAngle: .degrees(180 + from), endAngle: .degrees(180 + to), clockwise: false)
        }
    }

    /// A slot's whole wedge, from the dead zone to past the screen edge.
    private func wedge(_ layout: FanLayout, from: Double, to: Double) -> Path {
        Path { p in
            p.addArc(center: layout.corner, radius: layout.reach,
                     startAngle: .degrees(180 + from), endAngle: .degrees(180 + to), clockwise: false)
            p.addArc(center: layout.corner, radius: layout.deadZone,
                     startAngle: .degrees(180 + to), endAngle: .degrees(180 + from), clockwise: true)
            p.closeSubpath()
        }
    }

    private func slots(_ layout: FanLayout) -> some View {
        ForEach(Array(store.slots.enumerated()), id: \.element.id) { i, slot in
            let on = selected == i
            let size: CGFloat = on ? 76 : 60
            Image(systemName: slot.symbol)
                .font(.system(size: on ? 30 : 24, weight: .semibold))
                .foregroundStyle(on ? slot.color.onFill : .white)
                .frame(width: size, height: size)
                .background {
                    if on {
                        Circle().fill(slot.color.fill)
                            .shadow(color: slot.color.fill.opacity(0.65), radius: 20)
                    }
                }
                .fanGlass(Circle(), enabled: !on)
                .overlay(Circle().stroke(on ? Color.white.opacity(0.35) : Color.clear, lineWidth: 1))
                .position(layout.centre(ofSlot: i))
                .animation(reduceMotion ? nil : .spring(duration: 0.22, bounce: 0.35), value: on)
                .allowsHitTesting(false)
                // VoiceOver, Switch Control and Voice Control see plain buttons in slot order.
                .accessibilityElement()
                .accessibilityLabel("Slot \(i + 1), \(slot.name)")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { open(slot) }
        }
    }

    // MARK: Gesture

    private func drag(_ layout: FanLayout) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if !active {
                    active = true
                    ticks = 0
                    phase = .idle
                    haptics.prepare(store.haptics)
                }
                thumb = value.location
                let next = layout.slot(at: value.location, current: selected)
                guard next != selected else { return }
                if next != nil {
                    ticks += 1
                    // Fire on the touch event itself, never after an animation.
                    haptics.tick(store.haptics)
                }
                selected = next
            }
            .onEnded { _ in
                let picked = selected.flatMap { store.slots.indices.contains($0) ? store.slots[$0] : nil }
                active = false
                selected = nil
                if let picked {
                    haptics.open(store.haptics)
                    open(picked)
                } else {
                    haptics.cancel(store.haptics)
                    phase = .cancelled
                }
            }
    }

    private func open(_ slot: FanSlot) {
        guard let url = slot.url else {
            phase = .failed(slot.name)
            return
        }
        phase = .opened(slot.name)
        openURL(url) { accepted in
            if !accepted { phase = .failed(slot.name) }
        }
    }
}

extension View {
    /// Liquid Glass on iOS 26, a material before that.
    @ViewBuilder
    func fanGlass<S: Shape>(_ shape: S, enabled: Bool = true) -> some View {
        if !enabled {
            self
        } else if #available(iOS 26, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self.background(.ultraThinMaterial, in: shape)
        }
    }
}
