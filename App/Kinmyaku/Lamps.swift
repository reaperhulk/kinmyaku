import GameCore
import simd

/// Must match `Lamp` in Print.h.
struct Lamp {
    var position: SIMD2<Float>
    var radius: Float
    var strength: Float
    var violet: Float = 0
    var spare: Float = 0
}

/// The light carried by the player, which swings behind them, and the glow of things nearby.
struct Lamps {
    static let most = 12
    /// Where the lantern hangs, measured from the feet and ahead of them.
    static let hand = SIMD2<Float>(0.32, -0.38)

    private var carried: SIMD2<Float>?
    private var speed = SIMD2<Float>()

    /// Moves the lantern on by one drawn frame. It is a weight on a spring, so it lags and sways.
    mutating func update(feet: SIMD2<Float>, facing: Float, elapsed: Float) {
        let rest = feet + SIMD2(Self.hand.x * facing, Self.hand.y)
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
        carried = place
    }

    func list(for game: Game, feet: SIMD2<Float>, time: Double, reach: SIMD2<Float>) -> [Lamp] {
        let t = Float(time.truncatingRemainder(dividingBy: 3600))
        let sway = SIMD2(sin(t * 1.7) * 0.035, sin(t * 2.3 + 1) * 0.015)
        let flicker = 1 + 0.02 * sin(t * 7.1) * sin(t * 4.3 + 2)
        var lamps = [Lamp(position: (carried ?? feet + Self.hand) + sway,
                          radius: Float(game.lampRadius) * 1.2, strength: flicker)]

        // Crystals glow a little by themselves, slowly breathing.
        var glows: [(distance: Float, lamp: Lamp)] = []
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
