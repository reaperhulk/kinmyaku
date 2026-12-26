import CoreGraphics
import Foundation
import GameCore
import Testing
import UIKit
@testable import Kinmyaku

/// A screen must never open with a picture missing, and the map must never give away what is still buried.
@MainActor
struct ScreenArtTests {
    private func expectPicture(_ name: String) {
        let url = Bundle.main.url(forResource: "Assets/Screens", withExtension: nil)?.appending(path: name + ".png")
        #expect(url.flatMap { UIImage(contentsOfFile: $0.path) } != nil, "\(name) is missing")
    }

    @Test func everythingInTheGameHasItsPicture() {
        for place in Place.allCases { expectPicture("Stamps/\(place.rawValue)") }
        for repair in Repair.allCases {
            expectPicture("Repairs/\(repair.rawValue)_broken")
            expectPicture("Repairs/\(repair.rawValue)_mended")
        }
        for tool in Tool.allCases {
            for level in 0...tool.prices.count { expectPicture("Tools/\(tool.rawValue)_\(level + 1)") }
        }
        for name in ["springBoots", "rope", "letter", "grapple_line", "mirrorLamp", "divingBell", "umbrella", "cracker", "rocket"] { expectPicture("Tools/\(name)") }
        for treasure in Treasure.allCases { for ending in ["", "_broken"] { expectPicture("Treasures/\(treasure.rawValue)\(ending)") } }
        for name in ["light", "light_held", "shelf_board", "Glyphs/whistle"] { expectPicture(name) }
        for name in ["elara", "finn"] { expectPicture("Portraits/\(name)") }
        for ore in Ore.allCases { expectPicture("Icons/ore_\(ore)") }
        for achievement in Achievement.allCases { expectPicture(achievement.picture) }
        for lesson in HowTo.allCases { expectPicture("Lessons/\(lesson.rawValue)") }
        for sign in LessonSign.allCases { expectPicture("Glyphs/\(sign.picture)") }
        for name in ["cross", "ring", "square", "triangle", "bars", "arrow", "dpad", "thumbstick"] { expectPicture("Glyphs/\(name)") }
        for name in ["focus_ring", "focus_round", "pad_round", "pad_key", "pad_shoulder", "swing", "swing_held", "burst", "Glyphs/help", "Glyphs/heart", "Glyphs/house"] { expectPicture(name) }
    }

    @Test func theStickIsUnderTheOtherThumbWhenJumpIsOnTheLeft() {
        #expect(HowTo.walk.text(jumpOnLeft: false).contains("left thumb"))
        #expect(HowTo.walk.text(jumpOnLeft: true).contains("right thumb"))
        for lesson in HowTo.allCases { #expect(!lesson.text(jumpOnLeft: false).isEmpty) }
    }

    @Test func bothTypefacesLoad() {
        #expect(ScreenArt.hasLetters)
        #expect(UIFont(name: "ReggaeOne-Regular", size: 17) != nil)
        #expect(UIFont(name: "ZenOldMincho-Black", size: 17) != nil)
    }

    @Test func mapHidesABuriedCaveUntilItIsBrokenInto() {
        var world = World(width: 10, height: 12, fill: .soil)
        for y in 0...3 { world[5, y] = Tile(.air) }
        world[5, 6] = Tile(.air)
        let player = Vec2(5.5, 4)

        let before = MapState(world: world, progress: GameCore.Progress(), player: player)
        #expect(before.isOpen(5, 3))
        #expect(!before.isOpen(5, 6))
        #expect(before.player == Cell(5, 3))

        world[5, 4] = Tile(.air)
        world[5, 5] = Tile(.air)
        #expect(MapState(world: world, progress: GameCore.Progress(), player: player).isOpen(5, 6))
    }
}
