import GameCore

/// The sounds that the things around the player make by themselves: water, fires, chimes, bells and animals in the distance.
/// It names files and says how loud they are, and the app plays them.
public struct SceneSounds: Sendable {
    /// Something in the scenery that can be seen or nearly.
    public struct Thing: Sendable, Equatable {
        public let part: String, place: SIMD2<Float>
    }

    /// One sound to play now. `side` goes from -1 on the left to 1 on the right.
    public struct Cue: Sendable, Equatable {
        public let name: String, volume: Float, side: Float
    }

    /// What a part sounds like.
    enum Voice: Sendable, Equatable {
        case loop(String, level: Float = 1)
        /// One of `takes` files after a wait of so many seconds, and also when she brushes past if it `moves` easily.
        case single(String, takes: Int, wait: ClosedRange<Float>, moves: Bool = false)

        var files: [String] {
            switch self {
            case .loop(let name, _): [name]
            case .single(let name, 1, _, _): [name]
            case .single(let name, let takes, _, _): (1...takes).map { "\(name)_\($0)" }
            }
        }
    }

    /// By the name of the part. Nothing here hisses or rumbles like a vent or a boulder, because those are warnings.
    static let voices: [String: Voice] = {
        func now(_ name: String, _ takes: Int = 1, _ wait: ClosedRange<Float> = 14...36) -> Voice { .single(name, takes: takes, wait: wait) }
        func light(_ name: String, _ takes: Int = 1, _ wait: ClosedRange<Float> = 14...36) -> Voice { .single(name, takes: takes, wait: wait, moves: true) }
        var voices: [String: Voice] = [
            // The village.
            "wind_chime": light("wind_chime", 3, 9...26), "carp_father": now("carp_flap", 3, 8...20), "catch_flag": now("cloth_flap", 2),
            "tea_curtain": light("cloth_flap", 2), "bath_curtain": light("cloth_flap", 2), "pinwheel": now("pinwheel"), "festival_pinwheel_1": now("pinwheel"),
            "lift_wheel": now("lift_wheel"), "hung_boat": now("boat_rocks", 2), "scale_beam": now("scale_tips"), "great_drum": now("festival_drum", 1, 6...14),
            "windmill_sails": .loop("windmill_loop"), "bathhouse_mended": .loop("spring_loop", level: 0.7), "pagoda_mended": now("temple_bell", 1, 70...150),
            "shrine_bell": light("shrine_bell", 1, 40...90), "eave_icicles": now("icicle_falls", 2, 30...70), "snow_teahouse_mended": now("snow_slides", 2, 40...90),
            "snow_teahouse_broken": now("snow_slides", 2, 40...90), "maple_drift": light("leaves_kicked", 2, 60...120), "cherry_drift": light("leaves_kicked", 2, 60...120),
            // The rest of the town, once its people are back.
            "canal": .loop("spring_loop", level: 0.6), "moored_boat": now("boat_rocks", 2), "crane_home": now("boat_rocks", 2), "well_home": now("well_bucket", 1, 25...60), "laundry": light("cloth_flap", 2),
            "glass_float_1": light("glass_floats", 2), "glass_float_2": light("glass_floats", 2), "glass_float_3": light("glass_floats", 2),
            // Cedar Roots.
            "deer_scarer": now("deer_scarer", 1, 9...16), "bamboo_1": light("bamboo_knocks", 3), "bamboo_2": light("bamboo_knocks", 3), "hang_bell": light("shrine_bell"),
            "wish_plaques": light("wish_plaques", 2), "well_bucket": now("well_bucket"), "hang_cranes": light("paper_cranes", 2), "mushroom_glow": light("mushroom_glows"),
            "waterfall": .loop("waterfall_loop"), "stone_basin": .loop("rain_drips_loop"),
            // Fire and Ice.
            "hang_ice_chimes_1": light("ice_chimes", 3), "hang_ice_chimes_2": light("ice_chimes", 3), "frozen_fall": now("ice_sings", 3), "ice_arch": now("ice_sings", 3),
            "lava_bubble": now("lava_blob", 3, 5...14), "lava_pool": .loop("lava_loop"), "lava_fall": .loop("lava_loop"), "weather_cups": now("weather_cups"),
            "aurora_1": now("aurora", 1, 20...50), "pool_hot_spring": .loop("spring_loop"),
            // Rose City.
            "torch": .loop("fire_loop", level: 0.7), "tile_fountain": .loop("fountain_loop"), "sand_fall": .loop("sand_fall_loop"), "camel": now("camel_grumbles", 1, 18...50),
            "mint_tea_table": now("tea_poured", 1, 25...60), "hang_star_string": light("brass_star", 2), "oil_flame": now("lamp_catches", 1, 30...80),
            // Red Earth.
            "windpump_wheel": now("windpump", 1, 8...20), "tank_drip": now("tank_drip", 3, 4...9), "hang_gourds": light("gourds_knock", 2), "hang_vanilla": light("seed_pods", 2),
            "hang_tyre": light("tyre_swing"), "elephant": now("elephant_rumbles", 1, 20...50), "old_truck": now("truck_ticks"), "billy_can": now("billy_boils", 1, 10...24),
            "opal_big": now("opal_shimmers"), "camp_flame": .loop("fire_loop"),
            // Edge of the Sea.
            "hang_buoy_bell": light("buoy_bell", 2), "harp": light("harp_brushed", 1, 30...70), "bagpipes": now("bagpipe_sighs", 1, 30...70), "hang_bunting_shells": light("shell_bunting", 2),
            "glass_floats": light("glass_floats", 2), "clam_upper": now("clam_opens", 1, 20...50), "ship_wheel": now("ship_wheel"), "lighthouse": now("lighthouse_horn", 1, 35...80),
            "sheep": now("sheep_bleats", 2, 15...45), "highland_cow": now("highland_cow", 1, 20...55), "loch_monster": now("whale_song", 2, 25...60), "bubbles": now("bubbles_rise", 3, 6...18),
            // The Seam.
            "hang_shards": light("shards_chime", 3), "candle_flame": now("candle_lit", 1, 30...80), "gold_mote": now("gold_mote", 3, 8...22), "gold_fall": .loop("gold_fall_loop"),
            // Finn's room. His toys only sound when somebody walks into them.
            "mobile_arm": now("mobile_turns", 1, 12...26), "toy_blocks": light("blocks_tumble", 1, 200...400), "toy_ball": light("toy_ball", 1, 200...400),
            "toy_train": light("toy_train", 1, 200...400), "paper_star_lamp": now("star_lamp", 1, 25...60),
            // The places beside the mountain.
            "stone_light_flame": .loop("stone_light_loop"), "path_bowl": now("gold_mote", 3, 8...22), "spring_water": .loop("spring_loop"),
            "monkey_1": now("monkeys_bathe", 3, 7...18), "monkey_2": now("monkeys_bathe", 3, 7...18), "kiln_fire": .loop("kiln_fire_loop"),
            "garden_tree_bloom": .loop("almond_bees_loop"),
        ]
        for kelp in 1...3 { voices["kelp_\(kelp)"] = .loop("kelp_loop") }
        return voices
    }()

    /// Every file that can be asked for, for tests.
    public static var files: Set<String> {
        Set(voices.values.flatMap(\.files) + (1...Layer.allCases.count).map { "gate_\($0)" } + (1...3).flatMap { ["wind_gust_\($0)"] } + ["room_entered", "lamps_lit"]).union(SkyMoments.files).union(Fireworks.files)
    }
    public static let loops = Set(voices.values.compactMap { if case .loop(let name, _) = $0 { name } else { nil } })

    /// In tiles. A thing that far away is silent, and beside her it is as loud as it gets.
    static let reach: Float = 9
    /// At least so many seconds pass from one sound that comes by itself to the next, so that the mountain stays calm.
    static let pause: Float = 1.6

    private struct Wait { var left: Float, take: Int }
    private var waits: [String: Wait] = [:]
    /// What she stands beside now, so that it does not sound again until she has gone.
    private var touched: Set<String> = []
    private var quiet: Float = 0
    private var weather: Float = 20
    private var passed: Set<String> = []
    private var lampsWereLit: Bool?

    /// How loud each loop is now. A loop that is not named is silent.
    public private(set) var volumes: [String: Float] = [:]

    public init() {}

    static func loudness(_ away: SIMD2<Float>) -> Float {
        let share = max(0, 1 - (away * away).sum().squareRoot() / reach)
        return share * share * (3 - 2 * share)
    }

    /// Call a few times a second with everything near her.
    /// - Parameter gate: the border whose gate she stands in, and `room` is the hand-made room that she is in.
    /// - Parameter sky: only while she is in the village.
    public mutating func update(_ things: [Thing], listener: SIMD2<Float>, isMoving: Bool, gate: Int? = nil, room: String? = nil, sky: SkyState? = nil,
                                elapsed: Float) -> [Cue] {
        var cues: [Cue] = [], beside: Set<String> = []
        volumes = [:]
        quiet -= elapsed

        // Only the nearest of each kind is heard, or a row of torches would roar.
        var nearest: [String: (away: SIMD2<Float>, voice: Voice)] = [:]
        for thing in things {
            guard let voice = Self.voices[thing.part] else { continue }
            let away = thing.place - listener, name = voice.name
            if let other = nearest[name], (other.away * other.away).sum() <= (away * away).sum() { continue }
            nearest[name] = (away, voice)
        }
        for (name, thing) in nearest.sorted(by: { $0.key < $1.key }) {
            let volume = Self.loudness(thing.away)
            guard volume > 0.02 else { continue }
            switch thing.voice {
            case .loop(let file, let level): volumes[file] = volume * level
            case .single(_, let takes, let range, let moves):
                // The first time comes sooner, so that a place does not start out silent.
                var wait = waits[name] ?? Wait(left: .random(in: 1...range.lowerBound), take: .random(in: 0..<takes))
                wait.left -= elapsed
                let isBeside = moves && abs(thing.away.x) < 0.8 && abs(thing.away.y) < 2.6
                if isBeside { beside.insert(name) }
                let isBrushed = isBeside && isMoving && !touched.contains(name)
                if isBrushed || (wait.left <= 0 && quiet <= 0) {
                    wait.take = takes == 1 ? 0 : (wait.take + .random(in: 1..<takes)) % takes
                    wait.left = .random(in: range)
                    if !isBrushed { quiet = Self.pause }
                    cues.append(Cue(name: thing.voice.files[wait.take], volume: volume, side: Self.side(thing.away)))
                }
                waits[name] = wait
            }
        }
        // What is out of earshot starts over.
        waits = waits.filter { nearest[$0.key] != nil }
        touched = beside

        for name in [gate.map { "gate_\($0)" }, room.map { "room_\($0)" }].compactMap({ $0 }) where passed.insert(name).inserted {
            cues.append(Cue(name: name.hasPrefix("gate") ? name : "room_entered", volume: 1, side: 0))
        }
        if let sky { cues += update(sky, elapsed) }
        return cues
    }

    /// Wind now and then, and the lamps when night falls.
    private mutating func update(_ sky: SkyState, _ elapsed: Float) -> [Cue] {
        var cues: [Cue] = []
        let isDark = sky.hour == .dusk || sky.hour == .night
        if isDark, lampsWereLit == false { cues.append(Cue(name: "lamps_lit", volume: 1, side: 0)) }
        lampsWereLit = isDark
        weather -= elapsed
        if weather <= 0 {
            weather = .random(in: 25...60)
            cues.append(Cue(name: "wind_gust_\(Int.random(in: 1...3))", volume: 0.8, side: .random(in: -0.6...0.6)))
        }
        return cues
    }

    private static func side(_ away: SIMD2<Float>) -> Float { min(max(away.x / reach, -1), 1) * 0.7 }
}

extension SceneSounds.Voice {
    var name: String {
        switch self {
        case .loop(let name, _): name
        case .single(let name, _, _, _): name
        }
    }
}

extension Scenery {
    /// The sky over the village, for its sounds.
    public var skyState: SkyState { sky.state }

    /// The border whose gate is at this place.
    public func gate(at place: SIMD2<Float>) -> Int? {
        dressing.gates.gates.first { abs(Float($0.foot.x) + 0.5 - place.x) < 1.2 && abs(Float($0.foot.y + 1) - place.y) < 1.5 }?.border
    }

    /// Everything that stands in this view and is there now, by the name of its part.
    public func things(_ game: Game, _ view: View) -> [SceneSounds.Thing] {
        var things: [SceneSounds.Thing] = []
        func add(_ stage: Stage, where isShown: (Int) -> Bool = { _ in true }) {
            stage.forEach(in: view, where: isShown) { part, place in
                if SceneSounds.voices[part] != nil { things.append(.init(part: part, place: place)) }
            }
        }
        for room in dressing.rooms where abs(view.camera.y - (Float(room.layer.rawValue) + 0.5) * Float(Layer.rows)) < Float(Layer.rows) / 2 + view.reach.y {
            let shows = { (index: Int) in isShown(room.decor[index], game.world) }
            for stage in [room.wall, room.back, room.front] { add(stage, where: shows) }
        }
        for stage in madeRooms.stages(in: view) { add(stage) }
        if let nursery { add(nursery.stage) }
        if let place = game.sidePlace { things += placeThings(place, game) }
        if view.camera.y - view.reach.y < 0 {
            let strengths = conditions.map { $0.strength(game.progress.repairs, flourishes, sky.strength) }
            add(villageBack) { strengths[$0] > 0.5 }
        }
        if view.camera.y + view.reach.y > SeamHall.top { for stage in hall?.stages ?? [] { add(stage) } }
        return things
    }
}
