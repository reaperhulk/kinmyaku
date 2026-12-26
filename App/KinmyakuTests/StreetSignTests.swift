import GameCore
import Testing
@testable import Kinmyaku

/// The names under the street say what each building is and how it stands.
@MainActor
struct StreetSignTests {
    private func signs(_ session: GameSession) -> [StreetSign] { StreetSign.all(session.game) { session.scenery.door(of: $0).map(Double.init) } }

    @Test func aNewVillageShowsWhatIsOpenAndWhatIsBroken() {
        let signs = signs(GameSession(store: nil, seed: 7, sound: nil))
        #expect(signs.filter { $0.state == .open }.map(\.kind) == [.shop])
        #expect(signs.allSatisfy { $0.kind == .shop || $0.state == .broken })
        // All but the lamps, and the shrine, which has its turn last.
        #expect(signs.count == Repair.allCases.count - 1)
    }

    @Test func namesHaveRoomBesideEachOther() {
        let doors = signs(GameSession(store: nil, seed: 7, sound: nil)).map(\.x).sorted()
        for (one, next) in zip(doors, doors.dropFirst()) { #expect(next - one > 2.5) }
    }
}
