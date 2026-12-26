import CoreGraphics
import Foundation
import Testing
@testable import Kinmyaku

@MainActor struct PadTests {
    /// A page with a close button in the corner, two columns of buttons and a wide one below.
    private let places: [(String, CGRect)] = [
        ("close", CGRect(x: 340, y: 10, width: 44, height: 44)),
        ("a", CGRect(x: 20, y: 80, width: 170, height: 48)), ("b", CGRect(x: 200, y: 80, width: 170, height: 48)),
        ("c", CGRect(x: 20, y: 140, width: 170, height: 48)), ("d", CGRect(x: 200, y: 140, width: 170, height: 48)),
        ("wide", CGRect(x: 20, y: 200, width: 350, height: 48)),
    ]

    private func from(_ name: String, _ way: MenuFocus.Way) -> String? {
        let here = places.first { $0.0 == name }!.1
        return MenuFocus.next(from: here, to: places.filter { $0.0 != name }, way)
    }

    @Test func theStickGoesWhereItPoints() {
        #expect(from("a", .right) == "b" && from("b", .left) == "a" && from("a", .down) == "c" && from("d", .up) == "b")
        #expect(from("c", .down) == "wide" && from("d", .down) == "wide" && from("b", .up) == "close")
        #expect(from("a", .left) == nil && from("wide", .down) == nil && from("wide", .right) == nil)
    }

    @Test func everythingCanBeReached() {
        var seen: Set = ["a"], open = ["a"]
        while let name = open.popLast() {
            for way in MenuFocus.Way.allCases { if let next = from(name, way), seen.insert(next).inserted { open.append(next) } }
        }
        #expect(seen.count == places.count)
    }

    @Test func beginsAtTheFirstThatMatters() {
        var targets: [UUID: MenuFocus.Target] = [:]
        for (name, frame) in places { targets[UUID()] = .init(frame: frame, act: {}, isMinor: name == "close") }
        let first = MenuFocus.first(in: targets).flatMap { targets[$0] }
        #expect(first?.frame == places[1].1)
    }

    @Test func aLooseStickRests() {
        #expect(Pads.stick(0.1, 0.15) == .zero && Pads.way(of: SIMD2(0.4, 0.2)) == nil)
        #expect(Pads.stick(1, 0).x == 1 && Pads.way(of: SIMD2(0.2, 0.9)) == .down)
    }
}
