/// For enums whose cases have names. Swift compares and hashes those by name, letter by letter. This does it by the number of the case,
/// which matters for what is looked up many times a frame.
public protocol ByCase: Hashable, CaseIterable, RawRepresentable {}

extension ByCase {
    /// An enum with 2 to 256 plain cases is kept as one byte.
    @inlinable var number: UInt8 { unsafeBitCast(self, to: UInt8.self) }

    @inlinable public static func == (a: Self, b: Self) -> Bool { a.number == b.number }
    @inlinable public static func != (a: Self, b: Self) -> Bool { a.number != b.number }
    @inlinable public func hash(into hasher: inout Hasher) { hasher.combine(number) }
}
