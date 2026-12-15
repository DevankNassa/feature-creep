import CoreGraphics

/// Which way the thumb swipes to move through the slots.
enum SwipeDirection: String, Codable, CaseIterable, Identifiable {
    case auto, left, right, up, down

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: "Auto"
        case .left: "Left"
        case .right: "Right"
        case .up: "Up"
        case .down: "Down"
        }
    }

    var detail: String? {
        self == .auto ? "Swipe away from the side you start on" : nil
    }

    var symbol: String {
        switch self {
        case .auto: "arrow.left.and.right"
        case .left: "arrow.left"
        case .right: "arrow.right"
        case .up: "arrow.up"
        case .down: "arrow.down"
        }
    }

    /// Unit vector for a swipe that starts at `start`. Auto: start on the
    /// right half and slots run left (right thumb), else they run right.
    func axis(start: CGPoint, size: CGSize) -> CGVector {
        switch self {
        case .auto: start.x >= size.width / 2 ? CGVector(dx: -1, dy: 0) : CGVector(dx: 1, dy: 0)
        case .left: CGVector(dx: -1, dy: 0)
        case .right: CGVector(dx: 1, dy: 0)
        case .up: CGVector(dx: 0, dy: -1)
        case .down: CGVector(dx: 0, dy: 1)
        }
    }
}

/// One swipe: slots sit along a lane from where the thumb landed. Distance
/// travelled along the lane picks the slot, so it works anywhere on screen,
/// with either hand, without looking.
struct SwipeLayout {
    let start: CGPoint
    let axis: CGVector
    let count: Int
    let spacing: CGFloat

    /// Travel before slot 1. Back inside this, nothing is picked (cancel).
    static let deadZone: CGFloat = 28
    var deadZone: CGFloat { Self.deadZone }
    /// Extra travel past a boundary before the slot changes, so a thumb
    /// resting on an edge doesn't tick twice.
    let hysteresis: CGFloat = 8

    var isHorizontal: Bool { axis.dy == 0 }

    func travel(to p: CGPoint) -> CGFloat {
        (p.x - start.x) * axis.dx + (p.y - start.y) * axis.dy
    }

    func point(at distance: CGFloat) -> CGPoint {
        CGPoint(x: start.x + axis.dx * distance, y: start.y + axis.dy * distance)
    }

    /// Travel at the start of slot `k` (k == count: the end of the last one).
    func boundary(_ k: Int) -> CGFloat { deadZone + spacing * CGFloat(k) }

    var laneLength: CGFloat { boundary(count) }

    func centre(ofSlot i: Int) -> CGPoint {
        point(at: deadZone + spacing * (CGFloat(i) + 0.5))
    }

    /// The slot for the thumb at `p`, or nil back at the start. Swiping past
    /// the last slot keeps the last one, so a long swipe never cancels.
    func slot(at p: CGPoint, current: Int?) -> Int? {
        let d = travel(to: p)
        if let c = current {
            let low = boundary(c) - hysteresis
            let high = c == count - 1 ? CGFloat.greatestFiniteMagnitude : boundary(c + 1) + hysteresis
            if d >= low, d <= high { return c }
        }
        guard d >= deadZone, count > 0 else { return nil }
        return min(Int((d - deadZone) / spacing), count - 1)
    }
}
