public enum Place: String, Codable, Sendable, CaseIterable, Hashable {
    case japan, iceland, antarctica, jordan, egypt, morocco, australia, madagascar
    case botswana, tanzania, ireland, scotland, rapaNui, chile, italy
}

/// Hidden things that are kept for good once found.
public enum Find: Codable, Sendable, Hashable {
    case elara(Layer)
    case stamp(Place)
    case finn
    case ability(Ability)
    case treasure(Treasure)
    /// Only once somebody has asked for them. See Promises.swift.
    case letter(Letter)
    /// Only once Finn has been found. See FinnsJars.swift.
    case keepsake(Keepsake)
    /// The only thing that he gives to her. See FinnsDoors.swift.
    case pebble
}

public struct HiddenFind: Codable, Sendable, Equatable {
    public var find: Find
    /// The open tile it sits in, with ground directly below.
    public var cell: Cell
}

/// A crack in a cave floor that blows steam upward on a timer.
public struct Vent: Codable, Sendable, Equatable {
    public static let period = 3.2
    public static let blowing = 1.2
    public static let reach = 4.0
    /// The open tile above the crack.
    public var cell: Cell
    public var offset: Double

    public func isBlowing(at time: Double) -> Bool {
        (time + offset).truncatingRemainder(dividingBy: Self.period) < Self.blowing
    }
}
