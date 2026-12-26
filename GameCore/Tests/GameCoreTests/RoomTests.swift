import Foundation
import Testing
@testable import GameCore

private let rooms = Room.all

/// A recorded way from a door to a prize and out again. The quick tests play these back with the game's own rules.
private struct Proof: Codable, Equatable {
    /// Where the prize or Elara is, in the room.
    var goal: Cell
    var door: Int
    var moves: String
}

private extension RoomStage {
    /// The places in the room that somebody should be able to reach.
    var goals: [Cell] { room.cells(["*", "e"]) }

    func setting(_ goal: Cell) -> RoomStage {
        var stage = self
        stage.world.hidden = [HiddenFind(find: .finn, cell: Cell(goal.x + Self.margin, goal.y + Self.top))]
        return stage
    }

    /// Digs away part of what can be dug, and lets sand and water come to rest.
    func dug(_ share: Double, _ random: inout SplitMix64) -> RoomStage {
        var stage = self
        for y in 0..<world.height { for x in 0..<world.width {
            let material = world[x, y].material
            guard material.toughness != nil, material.requiredPickaxe <= room.pickaxeLevel, random.unit() < share else { continue }
            stage.world[x, y] = Tile(.air)
            stage.world.disturb(Cell(x, y))
        } }
        stage.settle()
        return stage
    }

    mutating func settle() {
        for _ in 0..<3_000 where !world.restless.isEmpty { _ = world.flow { _ in false } }
    }
}

extension Room: CustomTestStringConvertible { public var testDescription: String { name } }

private let everyAbility = Set(Ability.allCases)
/// The recordings hold jump as if nobody had an umbrella. Whoever has one can leave it shut, so they still prove a way.
private let umbrella: Set<Ability> = [.umbrella]

/// What a player is sure to have when they first get to a layer.
private func earlier(than layer: Layer) -> Set<Ability> { everyAbility.filter { $0.layer.rawValue < layer.rawValue } }

@Suite struct RoomTests {
    // MARK: The files

    @Test func everyFileIsARoom() throws {
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        #expect(FileManager.default.fileExists(atPath: folder.path))
        #expect(rooms.count >= 38 && Set(rooms.map(\.name)).count == rooms.count)
        for place in Place.allCases { #expect(rooms.count { $0.stamp == place } == 1, "\(place)") }
        for ability in Ability.allCases where ability != .umbrella { #expect(rooms.count { $0.tool == ability } == 1, "\(ability)") }
        for layer in Layer.allCases { #expect(rooms.contains { $0.home == layer && !$0.cells(["e"]).isEmpty }, "\(layer)") }
    }

    @Test(arguments: rooms) func isWellFormed(room: Room) {
        #expect((0..<5).contains(room.layer) && room.width <= 26 && room.height <= 20)
        for row in room.rows {
            #expect(row.count == room.width)
            for mark in row where mark != "?" { #expect(Room.legend[mark] != nil, "\(mark)") }
        }
        #expect(!room.doors.isEmpty && room.cells(["*"]).count <= 1)
        for door in room.doors {
            #expect(door.x == 0 || door.x == room.width - 1 || door.y == 0 || door.y == room.height - 1, "\(door)")
        }
        // Water fills its basin and stays there.
        var stage = RoomStage(room)
        for y in 1..<(stage.world.height - 1) { for x in 1..<(stage.world.width - 1) where stage.world.water(x, y) > 0 { stage.world.disturb(Cell(x, y)) } }
        let levels = stage.world.waterLevels
        stage.settle()
        #expect(stage.world.waterLevels == levels, "water runs out")
        // Whatever is hidden here belongs to this layer.
        if let stamp = room.stamp { #expect(stamp.layer == room.home) }
        if let tool = room.tool { #expect(tool.layer == room.home && room.needs.isEmpty) }
        if room.stamp != nil { #expect(room.needs.allSatisfy { $0.layer.rawValue <= room.layer }) }
        #expect(room.needs.count { $0.layer.rawValue >= room.layer } <= 1)
        // Finds, steam and doors at floor height rest on something.
        for cell in room.cells(["*", "e", "^"]) {
            #expect(![.air, .boulder].contains(RoomStage(room).world[cell.x + 3, cell.y + 7].material), "\(cell)")
        }
    }

    /// Nobody gets round a puzzle by digging in from the side: only doors lead inside.
    @Test(arguments: rooms.filter { !$0.needs.isEmpty }) func hasAFirmShell(room: Room) {
        var edge: [Cell] = [], seen: Set<Cell> = []
        for y in 0..<room.height { for x in 0..<room.width where x == 0 || y == 0 || x == room.width - 1 || y == room.height - 1 {
            if !room.doors.contains(Cell(x, y)) { edge.append(Cell(x, y)) }
        } }
        let rows = room.rows.map(Array.init)
        while let cell = edge.popLast() {
            guard rows.indices.contains(cell.y), rows[cell.y].indices.contains(cell.x), !"#O".contains(rows[cell.y][cell.x]), seen.insert(cell).inserted else { continue }
            #expect("?stchnNO".contains(rows[cell.y][cell.x]), "a way in at \(cell)")
            edge += [Cell(cell.x + 1, cell.y), Cell(cell.x - 1, cell.y), Cell(cell.x, cell.y + 1), Cell(cell.x, cell.y - 1)]
        }
    }

    // MARK: Playing them

    /// Plays the recordings: in at a door, to the prize, and out again, with no more than the room asks for.
    @Test(arguments: rooms) func canBeSolvedAndLeft(room: Room) throws {
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        let proofs = try JSONDecoder().decode([Proof].self, from: Data(contentsOf: folder.appending(path: "\(room.name).json")))
        let stage = RoomStage(room)
        let exits = Set(stage.porches.joined())
        #expect(Set(proofs.map(\.goal)) == Set(stage.goals))
        for proof in proofs {
            var game = stage.setting(proof.goal).visitor(at: proof.door, earlier(than: room.home).union(room.needs).subtracting(umbrella), pickaxe: room.pickaxeLevel)
            for letter in proof.moves { for _ in 0..<Move.ticks {
                for event in game.advance(Move(letter: letter).input) { #expect(event != .hurt && event != .fainted) }
            } }
            #expect(game.world.hidden.isEmpty, "the prize at \(proof.goal) was not reached")
            #expect(exits.contains(RoomSearch.cell(game)), "still inside after \(proof.moves.count) moves")
        }
    }

    /// The search has to be able to see a trap: here, a pit whose walls lean in over whoever falls into it.
    @Test func noticesATrap() {
        func strays(_ pit: [String]) -> Int {
            let room = Room(name: "trap", kind: .puzzle, layer: 0, needs: [], rows: pit, scenery: [])
            let stage = RoomStage(room), exits = Set(stage.porches.joined())
            var search = RoomSearch(goal: .everything, exits: exits, limit: 60_000)
            _ = search.run(from: stage.visitor(at: 0, [], pickaxe: 0))
            return search.strays().filter { search.game($0).player.grounded }.count
        }
        #expect(strays(["#########", "d.......#", "####.####", "####.####", "#.......#", "#.......#", "#.......#", "#.......#", "#########"]) > 0)
        #expect(strays(["#########", "d.......#", "####.####", "####.####", "####.####", "####.####", "#########"]) == 0)
    }

    // MARK: The long search
    // `ROOMS=1 swift test -c release -Xswiftc -enable-testing --filter RoomTests` also tries every way of moving through every
    // room, which takes a few minutes. `WRITE_PROOFS=folder` with it writes the recordings. `ROOM=name,name` picks rooms.

    static let environment = ProcessInfo.processInfo.environment
    static let isSearching = environment["ROOMS"] != nil
    static let searched = rooms.filter { room in environment["ROOM"].map { $0.split(separator: ",").contains(Substring(room.name)) } ?? true }

    /// Finds a way to everything in the room and out again, and records it.
    @Test(.enabled(if: isSearching), arguments: searched) func findsAWay(room: Room) throws {
        let stage = RoomStage(room), exits = Set(stage.porches.joined())
        var proofs: [Proof] = []
        for goal in stage.goals {
            // The first door that works. Each door has to lead out again, which `neverTrapsAnyone` checks.
            let door = stage.porches.indices.last!
            var player = RoomPlayer(stage.setting(goal).visitor(at: door, earlier(than: room.home).union(room.needs).subtracting(umbrella), pickaxe: room.pickaxeLevel))
            let isFound = player.reach(.prize, exits: exits, digs: 200)
            try #require(isFound, "no way to \(goal)")
            let isOut = player.reach(.out, exits: exits)
            try #require(isOut, "no way out from \(goal)")
            proofs.append(Proof(goal: goal, door: door, moves: String(player.moves.map(\.letter))))
        }
        if let folder = Self.environment["WRITE_PROOFS"] {
            let coder = JSONEncoder()
            coder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try coder.encode(proofs).write(to: URL(filePath: folder).appending(path: "\(room.name).json"))
        }
    }

    /// The prize cannot be had without the ability it asks for, even with the best boots that anyone could own by then.
    /// Spring boots and a run of well-timed wall jumps can stand in for the grapple line, as a reward for great skill.
    @Test(.enabled(if: isSearching), arguments: searched.filter { !$0.needs.isEmpty }) func asksForItsTool(room: Room) {
        let stage = RoomStage(room), exits = Set(stage.porches.joined())
        var abilities = earlier(than: room.home).subtracting(room.needs)
        if room.needs.contains(.grapple) { abilities.remove(.springBoots) }
        for goal in stage.room.cells(["*"]) { for door in [stage.porches.indices.last!] {
            var player = RoomPlayer(stage.setting(goal).visitor(at: door, abilities, pickaxe: room.pickaxeLevel, boots: room.layer))
            let isFound = player.reach(.prize, exits: exits, digs: 6)
            #expect(!isFound, "reached from door \(door) in \(player.moves.count) moves")
            if player.isCutShort { print("\(room.name): stopped before every way was tried") }
        } }
    }

    /// From anywhere that anyone can get to there is a way out or something left to dig, with or without abilities,
    /// and however much has been dug already.
    @Test(.enabled(if: isSearching), arguments: searched) func neverTrapsAnyone(room: Room) {
        var random = SplitMix64(seed: 11)
        var stages = [RoomStage(room)]
        for share in [1, 0.5, 0.25, 0.75] { stages.append(stages[0].dug(share, &random)) }
        for (number, stage) in stages.enumerated() { for abilities in [[], umbrella, earlier(than: room.home).union(room.needs)] as [Set<Ability>] {
            // Doors on one side of a room share a porch or see each other, so the first and last stand for all.
            for door in Set([0, stage.porches.count - 1]) {
                var stage = stage
                stage.world.hidden = []
                let porch = Set(stage.porches.joined())
                var search = RoomSearch(goal: .everything, exits: porch, limit: 120_000)
                let start = stage.visitor(at: door, abilities, pickaxe: room.pickaxeLevel)
                _ = search.run(from: start)
                if !search.isExhausted { print("\(room.name), digging \(number), \(abilities.count) abilities: stopped before every way was tried") }
                // States are rounded off, so anything that looks shut in is played on from exactly there.
                var places: Set<Cell> = []
                for stray in search.strays() where places.insert(RoomSearch.cell(search.game(stray))).inserted {
                    // Rounding can also end the second search early, right where it starts, so it gets a few beginnings:
                    // at once, or after standing still for a while.
                    let isOut = [0, 2, 5, 10].contains { wait in
                        var game = search.game(stray)
                        for _ in 0..<(wait * Move.ticks) { _ = game.advance(Input()) }
                        var player = RoomPlayer(game)
                        return player.reach(.out, exits: porch, limit: 500_000, digs: 25, hasAir: true)
                    }
                    #expect(isOut, "shut in at \(RoomSearch.cell(search.game(stray))), digging \(number), \(abilities.count) abilities")
                    if places.count > 12 { break }
                }
            }
        } }
    }
}

@Suite struct RoomPlacing {
    @Test(arguments: 1...(ProcessInfo.processInfo.environment["SEEDS"].flatMap(Int.init) ?? 60)) func fitsTheMountain(seed: Int) {
        let world = World(seed: UInt64(seed))
        for room in rooms where room.prize != nil { #expect(world.rooms.contains { $0.name == room.name }, "\(room.name)") }
        #expect(world.rooms.count >= rooms.count - 5)
        for (index, placed) in world.rooms.enumerated() {
            #expect(world.rooms[..<index].allSatisfy { !$0.touches(placed, gap: 1) })
            let room = Room.named(placed.name)!
            #expect(Layer.at(depth: placed.corner.y) == room.home && Layer.at(depth: placed.corner.y + placed.height) == room.home)
            // Nothing that is placed later may change a room.
            for (y, row) in room.rows.enumerated() { for (x, mark) in row.enumerated() where mark != "?" {
                #expect(world[placed.corner.x + x, placed.corner.y + y] == Room.legend[mark], "\(room.name) at \(x), \(y)")
            } }
            for door in room.doors {
                let step = room.wayOut(of: door), outside = world[placed.corner.x + door.x + step.x, placed.corner.y + door.y + step.y]
                #expect(outside.material == .air || outside.material.toughness != nil && outside.material.requiredPickaxe <= room.pickaxeLevel, "\(room.name)")
            }
        }
        // Finn's room and the way to the lift stay clear.
        for stop in Layer.allCases.dropFirst(1).map { LiftStop($0) } { for x in 0...4 { #expect(!world.isInRoom(x, stop.floor)) } }
        for left in [3, 30] { for y in 20...25 { for x in left..<(left + 7) { #expect(!world.isInRoom(x, y)) } } }
        // Elara sleeps in a room wherever one with a place for it was put in.
        for layer in Layer.allCases where world.rooms.contains(where: { placed in rooms.contains { $0.name == placed.name && $0.home == layer && !$0.cells(["e"]).isEmpty } }) {
            let elara = world.hidden.first { $0.find == .elara(layer) }!
            #expect(Room.all.filter { $0.home == layer }.contains { room in
                world.rooms.contains { placed in placed.name == room.name && room.cells(["e"]).contains(Cell(elara.cell.x - placed.corner.x, elara.cell.y - placed.corner.y)) }
            }, "\(layer)")
        }
    }

    /// Mountains from before there were hand-made rooms stay as they were.
    @Test func canBeLeftOut() { #expect(World(seed: 7, plan: 1).rooms.allSatisfy { SidePlace(rawValue: $0.name) != nil }) }
}
