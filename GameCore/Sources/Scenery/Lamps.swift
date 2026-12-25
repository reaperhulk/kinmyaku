import Foundation
import GameCore

/// Must match `Lamp` in Print.h.
public struct Lamp: Sendable {
    public var position: SIMD2<Float>
    public var radius: Float
    public var strength: Float
    public var violet: Float = 0
    public var spare: Float = 0

    public init(position: SIMD2<Float>, radius: Float, strength: Float, violet: Float = 0) {
        (self.position, self.radius, self.strength, self.violet) = (position, radius, strength, violet)
    }
}

/// The lights near the player: the lantern, crystals, and lamps that hang in the caves.
public enum Lamps {
    public static let most = 12
    /// Closer to the rock than this, its bent edges could cover the lantern and shut in the light.
    static let clearance: Float = 0.42

    /// The nearest place to a lantern that keeps away from the rock around the player.
    static func clear(of world: World, _ lantern: SIMD2<Float>, feet: SIMD2<Float>) -> SIMD2<Float> {
        let x = Int(feet.x.rounded(.down)), y = Int((feet.y - Float(Player.height) / 2).rounded(.down))
        let (left, top) = (Float(x), Float(y))
        var place = lantern
        if world.isSolid(x + 1, y) { place.x = min(place.x, left + 1 - clearance) }
        if world.isSolid(x - 1, y) { place.x = max(place.x, left + clearance) }
        if world.isSolid(x, y + 1) { place.y = min(place.y, top + 1 - clearance) }
        if world.isSolid(x, y - 1) { place.y = max(place.y, top + clearance) }
        return place
    }

    /// The lantern first, then the nearest of the others.
    public static func list(for game: Game, feet: SIMD2<Float>, lantern: SIMD2<Float>, brightness: Float, time: Double, reach: SIMD2<Float>,
                            glows others: [Scenery.Glow] = []) -> [Lamp] {
        let t = Float(time.truncatingRemainder(dividingBy: 3600))
        var lamps = [Lamp(position: clear(of: game.world, lantern, feet: feet), radius: Float(game.lampRadius) * 1.2, strength: brightness)]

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
        lamps += glows.prefix(most - 1).map(\.lamp)
        return lamps
    }
}

func distance(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float { ((a - b) * (a - b)).sum().squareRoot() }
