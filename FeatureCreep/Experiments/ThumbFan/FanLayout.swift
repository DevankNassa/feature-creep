import CoreGraphics
import Foundation

/// Geometry of the fan: a quarter circle centred on the bottom-right corner.
/// Slots are picked by the thumb's angle around the corner, not its
/// distance, so a natural sweep moves through them in order.
struct FanLayout {
    let size: CGSize
    let count: Int

    /// Angle 0° points left along the bottom edge, 90° points straight up.
    var corner: CGPoint { CGPoint(x: size.width, y: size.height) }
    var radius: CGFloat { min(size.width * 0.59, 260) }
    /// Inside this the thumb selects nothing (lift here to cancel). It's the
    /// only cancel area: everywhere else on screen picks a slot by angle, so
    /// the fan works without looking at it.
    var deadZone: CGFloat { radius * 0.25 }
    /// Distance to the far corner, so wedges can be drawn to the screen edge.
    var reach: CGFloat { hypot(size.width, size.height) }
    var span: Double { 90 / Double(max(count, 1)) }
    /// Extra angle the thumb must move past a boundary before the slot
    /// changes, so a thumb resting on an edge doesn't tick twice.
    let hysteresis: Double = 3

    func point(radius r: CGFloat, degrees: Double) -> CGPoint {
        let a = degrees * .pi / 180
        return CGPoint(x: corner.x - r * CGFloat(cos(a)), y: corner.y - r * CGFloat(sin(a)))
    }

    func centre(ofSlot i: Int) -> CGPoint {
        point(radius: radius, degrees: span * (Double(i) + 0.5))
    }

    func labelPoint(ofSlot i: Int) -> CGPoint {
        point(radius: radius + 100, degrees: span * (Double(i) + 0.5))
    }

    func polar(_ p: CGPoint) -> (distance: CGFloat, degrees: Double) {
        let dx = Double(corner.x - p.x)
        let dy = Double(corner.y - p.y)
        return (CGFloat(hypot(dx, dy)), atan2(dy, dx) * 180 / .pi)
    }

    /// The slot whose wedge holds the thumb, anywhere on screen, or nil in the
    /// dead zone.
    func slot(at p: CGPoint, current: Int?) -> Int? {
        let (r, deg) = polar(p)
        guard r >= deadZone, deg >= -20, deg <= 110 else { return nil }
        if let c = current,
           deg >= span * Double(c) - hysteresis,
           deg <= span * Double(c + 1) + hysteresis {
            return c
        }
        let clamped = min(max(deg, 0), 89.999)
        return min(Int(clamped / span), count - 1)
    }
}
