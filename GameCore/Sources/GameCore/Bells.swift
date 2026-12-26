/// Three halls below the pagoda that sing. The bells of a hall sound one after another, each with a light, and whoever knocks them in the
/// same order opens the floor to the next hall. The first phrase has three notes, the second four, the last five.
///
/// It cannot go wrong: after a wrong note the hall sings its phrase again, and no way ever shuts.
extension SidePlace {
    public struct Song: Sendable {
        /// Where the hall listens. It is the middle of what belongs to this phrase.
        public let stone: Cell
        /// From the lowest to the highest.
        public let bells: [Cell]
        /// Numbers of the bells, in order.
        public let phrase: [Int]
        /// What opens afterwards. The last phrase has nothing left to open.
        public let floor: [Cell]
    }

    public var songs: [Song] { Self.allSongs[self]! }

    private static let phrases = [[0, 2, 1], [1, 0, 3, 2], [4, 2, 3, 0, 1]]
    private static let allSongs = Dictionary(uniqueKeysWithValues: allCases.map { place in (place, place.readSongs()) })

    private func readSongs() -> [Song] {
        let stones = cells(["A"]), bells = "ijlmo".map { cells([$0]) }, floors = "uv".map { cells([$0]) }
        return stones.enumerated().map { index, stone in
            // A hall ends where its floor is.
            let top = index == 0 ? 0 : stones[index - 1].y
            return Song(stone: stone, bells: bells.compactMap { $0.first { $0.y > top && $0.y <= stone.y } }, phrase: Self.phrases[index],
                        floor: index < floors.count ? floors[index] : [])
        }
    }
}

/// What is over in a moment, so it is never saved: when the hall began to sing, how much of it has been heard, and when each bell last sounded.
public struct Singing: Codable, Sendable, Equatable {
    var begins: Double?
    var heard = 0
    var rangAt: [Cell: Double] = [:]
}

extension KeyedDecodingContainer {
    func decode(_: Singing.Type, forKey key: Key) throws -> Singing { Singing() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: Singing, forKey key: Key) throws {}
}

extension Game {
    /// Seconds from one note to the next, after she has come in, after a wrong note, before the hall sings again to somebody
    /// who waits, and to somebody who has stopped on the way to the next bell.
    static let noteLength = 0.7, firstPause = 0.8, wrongPause = 1.2, longPause = 6.0, stillPause = 4.0

    /// How many phrases she has rung back.
    public func sung(in place: SidePlace) -> Int { whereInSongs(place).song }
    /// How many notes of the next phrase she has.
    public func songNote(in place: SidePlace) -> Int { whereInSongs(place).note }

    private func whereInSongs(_ place: SidePlace) -> (song: Int, note: Int) {
        var left = promises.notes[place, default: 0]
        for (index, song) in place.songs.enumerated() {
            guard left >= song.phrase.count else { return (index, left) }
            left -= song.phrase.count
        }
        return (place.songs.count, 0)
    }

    func nextSong(in place: SidePlace) -> SidePlace.Song? { place.songs.dropFirst(sung(in: place)).first }

    /// True in the hall that a phrase belongs to.
    func isWithEarshot(of song: SidePlace.Song) -> Bool { (0..<8).contains(Double(song.stone.y + 1) - player.position.y + 0.5) }

    /// 1 when a bell has just sounded, and less and less until it is silent.
    public func ringing(of bell: Cell) -> Double {
        guard let start = singing.rangAt[bell], time - start < 2 else { return 0 }
        return max(0, 1 - (time - start) / 2)
    }
    /// Seconds since a bell last sounded, for the way it swings.
    public func sinceRang(_ bell: Cell) -> Double? { singing.rangAt[bell].map { time - $0 } }

    /// The bell that a knock would ring.
    public var nearBell: Cell? {
        guard let place = sidePlace, let song = place.songs.first(where: isWithEarshot) else { return nil }
        let p = player.position
        func gap(_ cell: Cell) -> Double { abs(p.x - Double(cell.x) - 0.5) }
        return song.bells.filter { gap($0) < 1.2 && (0.6..<3.2).contains(p.y - Double($0.y)) }.min { gap($0) < gap($1) }
    }

    mutating func ringBells(_ input: Input, _ events: inout [Event]) {
        guard let place = sidePlace, !place.songs.isEmpty else { return }
        if input.swing, !swing.wasHeld, let bell = nearBell, let here = place.songs.first(where: isWithEarshot) {
            knock(bell, of: here, in: place, &events)
            return
        }
        guard let song = nextSong(in: place), isWithEarshot(of: song) else { singing.begins = nil; singing.heard = 0; return }
        guard let begins = singing.begins else { 
            // After a break in the middle of a phrase she may go on where she was.
            (singing.begins, singing.heard) = (time + (songNote(in: place) > 0 ? Self.longPause : Self.firstPause), 0)
            return
        }
        // On her way from one bell to the next it does not interrupt her. Standing still is how she asks to hear it again.
        if songNote(in: place) > 0, !player.grounded || abs(player.velocity.x) > 0.5 { singing.begins = max(begins, time + Self.stillPause); return }
        guard time >= begins + Double(singing.heard) * Self.noteLength else { return }
        if singing.heard == song.phrase.count {
            (singing.begins, singing.heard) = (time + Self.longPause, 0)
            return
        }
        // It sings from the start for somebody who has stopped in the middle, so that she can begin again.
        if singing.heard == 0 { promises.notes[place, default: 0] -= songNote(in: place) }
        let note = song.phrase[singing.heard]
        singing.heard += 1
        ring(song.bells[note], note, isHers: false, &events)
    }

    private mutating func ring(_ bell: Cell, _ note: Int, isHers: Bool, _ events: inout [Event]) {
        singing.rangAt[bell] = time
        events.append(.rang(bell, note: note, isHers: isHers))
    }

    private mutating func knock(_ bell: Cell, of song: SidePlace.Song, in place: SidePlace, _ events: inout [Event]) {
        let note = song.bells.firstIndex(of: bell)!
        ring(bell, note, isHers: true, &events)
        // In a hall that is done, the bells are there to be played with.
        guard let next = nextSong(in: place), next.stone == song.stone else { return }
        // Her answer comes first. The hall waits until she has stopped for a while.
        (singing.begins, singing.heard) = (time + Self.longPause, 0)
        let done = songNote(in: place)
        guard song.phrase[done] == note else {
            // The wrong note may be the first of the phrase again.
            promises.notes[place, default: 0] -= done
            if done > 0, song.phrase[0] == note { promises.notes[place, default: 0] += 1; return }
            singing.begins = time + Self.wrongPause
            events.append(.misheard(bell))
            return
        }
        promises.notes[place, default: 0] += 1
        guard done + 1 == song.phrase.count else { return }
        (singing.begins, singing.heard) = (nil, 0)
        openFloors()
        events.append(.sungBack(song.stone, left: place.songs.count - sung(in: place)))
        if isAwake(place) { events.append(.gateOpened(place)) }
    }

    /// Also for a loaded game, whose places may just have been built again.
    mutating func openFloors() {
        for place in promises.notes.keys { for cell in place.songs.prefix(sung(in: place)).flatMap(\.floor) { world[cell.x, cell.y] = Tile(.air) } }
    }
}
