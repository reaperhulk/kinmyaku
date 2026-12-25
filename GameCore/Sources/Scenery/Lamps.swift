import Foundation
import GameCore

/// Must match `Lamp` in Print.h.
public struct Lamp: Sendable {
    public var position: SIMD2<Float>
    public var radius: Float
    public var strength: Float
    public var violet: Float = 0
    public var spare: Float = 0
}

/// The light carried by the player, which swings behind them, and the glow of things nearby.
public struct Lamps: Sendable {
    public static let most = 12
    /// Where the lantern hangs, measured from the feet and ahead of them.
    public static let hand = SIMD2<Float>(0.32, -0.38)

    /// Closer to the rock than this, its bent edges could cover the lantern and shut in the light.
    static let clearance: Float = 0.42

    private(set) var carried: SIMD2<Float>?
    private var speed = SIMD2<Float>()

    public init() {}

    /// Moves the lantern on by one drawn frame. It is a weight on a spring, so it lags and sways.
    public mutating func update(feet: SIMD2<Float>, facing: Float, elapsed: Float, in world: World) {
        let rest = Self.clear(of: world, feet + SIMD2(Self.hand.x * facing, Self.hand.y), feet)
        guard var place = carried, distance(place, rest) < 2 else {
            carried = rest
            speed = .zero
            return
        }
        let steps = max(1, Int((elapsed * 240).rounded(.up)))
        let h = elapsed / Float(steps)
        for _ in 0..<steps {
            speed += ((rest - place) * 260 - speed * 17) * h
            place += speed * h
        }
        carried = Self.clear(of: world, place, feet)
    }

    /// The nearest place to this one that keeps away from the rock around the player.
    private static func clear(of world: World, _ place: SIMD2<Float>, _ feet: SIMD2<Float>) -> SIMD2<Float> {
        let x = Int(feet.x.rounded(.down)), y = Int((feet.y + hand.y).rounded(.down))
        let (left, top) = (Float(x), Float(y))
        var place = place
        if world.isSolid(x + 1, y) { place.x = min(place.x, left + 1 - clearance) }
        if world.isSolid(x - 1, y) { place.x = max(place.x, left + clearance) }
        if world.isSolid(x, y + 1) { place.y = min(place.y, top + 1 - clearance) }
        if world.isSolid(x, y - 1) { place.y = max(place.y, top + clearance) }
        return place
    }

    /// The player's own lamp, then the nearest of the other lights.
    public func list(for game: Game, feet: SIMD2<Float>, time: Double, reach: SIMD2<Float>, glows others: [Scenery.Glow] = []) -> [Lamp] {
        let t = Float(time.truncatingRemainder(dividingBy: 3600))
        let sway = SIMD2(sin(t * 1.7) * 0.035, sin(t * 2.3 + 1) * 0.015)
        let flicker = 1 + 0.02 * sin(t * 7.1) * sin(t * 4.3 + 2)
        var lamps = [Lamp(position: (carried ?? feet + Self.hand) + sway,
                          radius: Float(game.lampRadius) * 1.2, strength: flicker)]

        // Crystals glow a little by themselves, slowly breathing.
        var glows: [(distance: Float, lamp: Lamp)] = others.map { glow in
            let sway = SIMD2(sin(t * 1.4 + glow.place.x * 3) * 0.03, 0)
            return (distance(glow.place, feet) - glow.radius, Lamp(position: glow.place + sway, radius: glow.radius, strength: glow.strength))
        }
        let columns = Int(feet.x - reach.x) - 1 ... Int(feet.x + reach.x) + 1
        let rows = max(0, Int(feet.y - reach.y) - 1) ... max(0, Int(feet.y + reach.y) + 1)
        for y in rows {
            for x in columns where game.world[x, y].ore == .amethyst {
                let place = SIMD2(Float(x) + 0.5, Float(y) + 0.5)
                let breath = 0.30 + 0.04 * sin(t * 0.9 + Float(x * 3 + y))
                glows.append((distance(place, feet), Lamp(position: place, radius: 1.7, strength: breath, violet: 1)))
            }
        }
        glows.sort { $0.distance < $1.distance }
        lamps += glows.prefix(Self.most - 1).map(\.lamp)
        return lamps
    }
}

func distance(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float { ((a - b) * (a - b)).sum().squareRoot() }
