import SwiftUI
import UIKit

/// Swipe anywhere: slots line up from where the thumb lands, one haptic tick
/// per slot entered, lift to open the slot under the thumb. Slide back to the
/// start and lift to cancel.
struct FanView: View {
    let store: FanStore

    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var haptics = FanHaptics()
    @State private var layout: SwipeLayout?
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

    private static let red = Color(red: 1, green: 0.41, blue: 0.38)

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                readout
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let layout {
                    lane(layout)
                    chips(layout)
                    if let i = selected, store.slots.indices.contains(i) {
                        Text(store.slots[i].name)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16)
                            .frame(height: 34)
                            .fanGlass(Capsule())
                            .position(labelPoint(layout, slot: i, size: geo.size))
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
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
            .gesture(drag(size: geo.size))
        }
        .background(Color(white: 0.03))
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: Readout

    private var directionWord: String {
        switch store.direction {
        case .auto: "sideways"
        case .left: "left"
        case .right: "right"
        case .up: "up"
        case .down: "down"
        }
    }

    @ViewBuilder
    private var readout: some View {
        let current = selected.flatMap { store.slots.indices.contains($0) ? store.slots[$0] : nil }
        VStack(alignment: .leading, spacing: 12) {
            if layout != nil, let slot = current, let i = selected {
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
                        "\(ticks) \(ticks == 1 ? "tick" : "ticks") felt on the way. Slide back to the start to cancel.")
            } else if layout != nil {
                bigWord("0 ticks", ticks > 0 ? Self.red : .primary)
                dots(filled: 0, color: .white)
                caption(ticks > 0 ? "Let go here to cancel" : "Swipe \(directionWord) to pick a slot",
                        "Letting go here cancels. Swiping past the last slot keeps the last one.")
            } else {
                switch phase {
                case .idle:
                    bigWord("Swipe", .primary)
                    if store.direction == .auto {
                        caption("Touch anywhere, swipe sideways",
                                "Right thumb swipes left, left thumb swipes right. One tick per slot; let go to open.")
                    } else {
                        caption("Touch anywhere, swipe \(directionWord)", "One tick per slot; let go to open.")
                    }
                case .opened(let name):
                    bigWord("Opened", .primary)
                    caption("Opening \(name)", "Swipe again any time.")
                case .cancelled:
                    bigWord("Cancel", Self.red)
                    caption("Nothing opens", "Slide back to where you started and let go to cancel.")
                case .failed(let name):
                    bigWord("Didn't open", Self.red)
                    caption("\(name) couldn't be opened", "Check its link or Shortcut name in Settings.")
                }
                tickOrder
                    .padding(.top, 36)
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: selected)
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
        .accessibilityElement(children: .combine)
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

    /// The slots in tick order, shown while idle. VoiceOver, Switch Control
    /// and Voice Control get them as plain buttons.
    private var tickOrder: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tick order")
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(store.slots.enumerated()), id: \.element.id) { i, slot in
                    VStack(spacing: 6) {
                        Image(systemName: slot.symbol)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(slot.color.onFill)
                            .frame(width: 44, height: 44)
                            .background(slot.color.fill, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .overlay(alignment: .bottomTrailing) { badge(i + 1).offset(x: 6, y: 6) }
                        Text(slot.name)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement()
                    .accessibilityLabel("Slot \(i + 1), \(slot.name)")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { open(slot) }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func badge(_ n: Int) -> some View {
        Text("\(n)")
            .font(.caption2.weight(.heavy))
            .foregroundStyle(.black)
            .frame(width: 20, height: 20)
            .background(.white, in: Circle())
    }

    // MARK: Lane drawing

    private func lane(_ layout: SwipeLayout) -> some View {
        let perp = CGVector(dx: -layout.axis.dy, dy: layout.axis.dx)
        let travel = layout.travel(to: thumb)
        let color = selected.flatMap { store.slots.indices.contains($0) ? store.slots[$0].color.fill : nil } ?? .white
        let cancelling = selected == nil && ticks > 0
        return ZStack {
            Path { p in
                p.move(to: layout.start)
                p.addLine(to: layout.point(at: layout.laneLength))
            }
            .stroke(.white.opacity(0.07), style: StrokeStyle(lineWidth: 72, lineCap: .round))

            ForEach(0...layout.count, id: \.self) { k in
                let d = layout.boundary(k)
                let c = layout.point(at: d)
                Path { p in
                    p.move(to: CGPoint(x: c.x + perp.dx * 14, y: c.y + perp.dy * 14))
                    p.addLine(to: CGPoint(x: c.x - perp.dx * 14, y: c.y - perp.dy * 14))
                }
                .stroke(.white.opacity(d <= travel ? 0.75 : 0.2), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }

            if travel > 0 {
                Path { p in
                    p.move(to: layout.start)
                    p.addLine(to: layout.point(at: travel))
                }
                .stroke(color.opacity(0.55), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            }

            Circle()
                .fill(cancelling ? Self.red.opacity(0.22) : .white.opacity(0.06))
                .overlay(Circle().stroke(cancelling ? Self.red.opacity(0.8) : .white.opacity(0.3),
                                         style: StrokeStyle(lineWidth: 1.5, dash: [3, 4])))
                .frame(width: layout.deadZone * 2, height: layout.deadZone * 2)
                .position(layout.start)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func chips(_ layout: SwipeLayout) -> some View {
        ForEach(Array(store.slots.enumerated()), id: \.element.id) { i, slot in
            let on = selected == i
            let size: CGFloat = on ? 64 : 48
            Image(systemName: slot.symbol)
                .font(.system(size: on ? 26 : 20, weight: .semibold))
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
                .overlay(alignment: .bottomTrailing) { badge(i + 1).offset(x: 5, y: 5) }
                .opacity(selected == nil && ticks > 0 ? 0.45 : 1)
                .position(layout.centre(ofSlot: i))
                .animation(reduceMotion ? nil : .spring(duration: 0.22, bounce: 0.35), value: on)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// Above the chip for a sideways lane; beside it, toward the middle of
    /// the screen, for an up or down lane.
    private func labelPoint(_ layout: SwipeLayout, slot i: Int, size: CGSize) -> CGPoint {
        let c = layout.centre(ofSlot: i)
        if layout.isHorizontal {
            return CGPoint(x: c.x, y: c.y - 58)
        }
        return CGPoint(x: c.x > size.width / 2 ? c.x - 110 : c.x + 110, y: c.y)
    }

    // MARK: Gesture

    private func drag(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if layout == nil {
                    let start = value.startLocation
                    layout = SwipeLayout(start: start,
                                         axis: store.direction.axis(start: start, size: size),
                                         count: store.slots.count,
                                         spacing: CGFloat(store.spacing))
                    selected = nil
                    ticks = 0
                    phase = .idle
                    haptics.prepare(store.haptics)
                }
                guard let layout else { return }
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
                let moved = ticks > 0
                layout = nil
                selected = nil
                if let picked {
                    haptics.open(store.haptics)
                    open(picked)
                } else if moved {
                    haptics.cancel(store.haptics)
                    phase = .cancelled
                } else {
                    phase = .idle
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
