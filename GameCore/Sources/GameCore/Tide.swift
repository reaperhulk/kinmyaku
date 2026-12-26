import Foundation

/// A cave that the sea breathes in and out of. The water stands still for a while at the bottom and at the top, and the way on is a walk at
/// low water and a swim at high water. Nobody has to be quick: whoever misses one only waits for the next.
public struct Tide: Sendable, Equatable {
    /// Rows of the surface, below the top of the place. Smaller is higher.
    let low, high: Double
    /// Seconds from one low water to the next.
    let period: Double

    /// The row of the surface.
    public func line(at time: Double) -> Double { low + (high - low) * fullness(at: time) }

    /// From 0 at low water to 1 at high water.
    public func fullness(at time: Double) -> Double {
        let swing = min(max(0.5 - 0.72 * cos(2 * .pi * time / period), 0), 1)
        return swing * swing * (3 - 2 * swing)
    }

    public func isRising(at time: Double) -> Bool { (time / period).truncatingRemainder(dividingBy: 1) < 0.5 }
}

extension SidePlace {
    public var tide: Tide? { self == .tideCave ? Tide(low: 25.6, high: 10.3, period: 40) : nil }
}

extension Game {
    /// Rows of the world where the sea stands now, in a place that has one.
    public func seaLine(in place: SidePlace) -> Double? { place.tide.map { Double(place.top) + $0.line(at: time) } }

    /// Runs only while somebody is there to see it.
    mutating func moveTide(_ events: inout [Event]) {
        guard let place = sidePlace, let tide = place.tide, let line = seaLine(in: place) else { return }
        guard (time / World.flowInterval).rounded(.down) != ((time - Game.step) / World.flowInterval).rounded(.down) else { return }
        if tide.isRising(at: time) != tide.isRising(at: time - World.flowInterval) { events.append(.tideTurned(isRising: tide.isRising(at: time))) }
        let room = place.room, corner = place.corner
        for y in place.top..<(place.top + room.height) {
            let depth = Int((min(max(Double(y + 1) - line, 0), 1) * Double(World.fullWater)).rounded())
            for x in corner.x..<(corner.x + room.width) where !world.isSolid(x, y) && world.water(x, y) != depth { world.setWater(x, y, depth) }
        }
    }
}
