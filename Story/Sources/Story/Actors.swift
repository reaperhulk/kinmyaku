import Foundation
import GameCore
import Puppets
import Scenery

/// The miner, walking where a scene sends her.
struct Lead: Sendable {
    private(set) var miner = Miner()
    private var player: Player
    private var x: Double

    init(_ player: Player, x: Double, y: Double = 0, facing: Double = 1, sits: Bool = false) {
        self.player = player
        self.x = x
        self.player.velocity = .zero
        self.player.grounded = true
        self.player.facing = facing
        self.player.position = Vec2(x, y)
        // A drawn lantern burns well, however little is left in the game.
        self.player.lampLeft = max(self.player.lampLeft, 60)
        self.player.invulnerable = 0
        miner.sits = sits
        // She cannot be drawn before her first step.
        update(1 / 60, x: x, y: y)
    }

    var carriesElara: Bool {
        get { miner.carriesElara }
        set { miner.carriesElara = newValue }
    }

    mutating func cheer() { miner.cheer() }

    /// - Parameters:
    ///   - look: 1 to look down and -1 to look up.
    ///   - facing: which way to turn while standing still.
    mutating func update(_ dt: Double, x next: Double, y: Double = 0, look: Double = 0, facing: Double? = nil, friend: Vec2? = nil, events: [Event] = [],
                         pack: [Ore: Int] = [:]) {
        player.velocity.x = (next - x) / dt
        x = next
        if abs(player.velocity.x) > 0.05 { player.facing = player.velocity.x < 0 ? -1 : 1 } else if let facing { player.facing = facing }
        player.position = Vec2(x, y)
        let carries = carriesElara
        miner.update(dt, position: player.position, player: player, input: Input(move: Vec2(0, look)), pack: pack, digging: nil, friend: friend, events: events)
        miner.carriesElara = carries
    }

    var figure: Cast.Figure {
        var figure = Cast.Figure()
        miner.draw(into: &figure.mesh)
        return figure
    }

    var lamp: Lamp { Lamp(position: SIMD2<Float>(miner.lamp), radius: 5.4, strength: Float(miner.lampBrightness)) }
}

/// Elara, sitting, who can also hop along a path.
struct Hopper: Sendable {
    struct Hop: Sendable {
        var start, length: Double
        var from, to: SIMD2<Float>
        var height: Float
        /// Shrinks and goes, as when she dives into the crack.
        var leaves = false
    }

    private var elara: Elara
    private let home: SIMD2<Float>
    let hops: [Hop]

    init(at x: Double, y: Double = 0, hops: [Hop] = []) {
        elara = Elara(sittingAt: Vec2(x, y))
        home = SIMD2(Float(x), Float(y))
        self.hops = hops
    }

    mutating func update(_ dt: Double, looksAt place: SIMD2<Float>) {
        elara.update(dt, miner: Vec2(Double(place.x), Double(place.y)), basket: .zero)
    }

    func figure(at time: Double) -> Cast.Figure? {
        var figure = Cast.Figure()
        elara.draw(into: &figure.mesh)
        guard let hop = hops.last(where: { $0.start <= time }) else { return figure }
        let part = Float(min((time - hop.start) / hop.length, 1))
        if hop.leaves, part >= 1 { return nil }
        let flight = part * part * (3 - 2 * part) * 0.35 + part * 0.65
        let lift: Float = hop.height * 4 * part * (1 - part), climb: Float = hop.height * 4 * (1 - 2 * part)
        let place = mix(hop.from, hop.to, flight) - SIMD2(0, lift)
        let path = hop.to - hop.from
        let slope = atan2(path.y - climb, abs(path.x) + 0.3)
        let way: Float = hop.to.x < hop.from.x ? -1 : 1
        // She leans into the leap and stretches a little along it.
        figure.mesh.move(about: home - SIMD2(0, 0.15), by: place - home, angle: part < 1 ? way * slope * 0.5 : 0,
                         size: hop.leaves ? 1 - 0.55 * max(0, part - 0.35) / 0.65 : 1)
        if hop.leaves { figure.opacity = min(1, (1 - part) * 4) }
        return figure
    }
}
