import GameCore

/// Something that has just been picked up. More of the same ore soon after joins it.
struct Pickup: Equatable, Identifiable {
    let id: Int
    let ore: Ore
    /// Coins for one piece. Nothing for gold, which is never sold.
    let worth: Int
    var count: Int
    fileprivate(set) var end: Double

    var total: Int { worth * count }
}

/// The last few pickups, so that several at once stay readable.
struct PickupLog: Equatable {
    static let seconds = 1.6
    static let most = 4
    private(set) var pickups: [Pickup] = []
    private var lastID = 0

    init() {}

    mutating func add(_ ore: Ore, worth: Int, count: Int = 1, at time: Double) {
        if let index = pickups.firstIndex(where: { $0.ore == ore && $0.worth == worth }) {
            pickups[index].count += count
            pickups[index].end = time + Self.seconds
            return
        }
        lastID += 1
        pickups.append(Pickup(id: lastID, ore: ore, worth: worth, count: count, end: time + Self.seconds))
        if pickups.count > Self.most { pickups.removeFirst() }
    }

    /// Takes away those that have been seen for long enough. Call it on every step: it changes nothing until one ends.
    mutating func expire(at time: Double) {
        if pickups.contains(where: { $0.end <= time }) { pickups.removeAll { $0.end <= time } }
    }
}
