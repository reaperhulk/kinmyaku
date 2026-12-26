import Foundation
import GameCore
import Puppets
import Scenery
import Testing
@testable import Story

private let screens = [SIMD2<Float>(440, 956), SIMD2(466, 678), SIMD2(669, 951), SIMD2(951, 669), SIMD2(669, 440), SIMD2(340, 951),
    SIMD2(1032, 1376), SIMD2(1376, 1032), SIMD2(834, 1194), SIMD2(1194, 834)]
private let parts = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World/Parts").standardizedFileURL
private let sheets: [SceneName: PartSheet] = Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, try! PartSheet(contentsOf: parts.appending(path: "\($0.rawValue)/parts.json"))) })

struct StoryTests {
    let game = Game(world: World(seed: 7))

    private func player(_ scene: StoryScene) -> StoryPlayer { StoryPlayer(scene, game, Scenery(game.world, sheets: sheets), sheets: sheets) }

    /// Plays to the end, or to where the scene waits, and hands over every frame that is asked for.
    private func play(_ scene: StoryScene, every gap: Double, _ look: (StoryFrame, Double) -> Void) -> [StoryCue] {
        var player = player(scene), next = 0.0, cues: [StoryCue] = []
        for _ in 0..<(130 * 60) {
            if player.time >= next { look(player.frame(screens[0]), player.time); next += gap }
            if player.isWaiting { cues += player.close() }
            if player.isFinished { break }
            cues += player.update(1.0 / 60)
        }
        #expect(player.isFinished)
        return cues
    }

    @Test(arguments: StoryScene.allCases) func everyMomentCanBeDrawn(_ scene: StoryScene) {
        let sets = player(scene).sets, scenery = Scenery(game.world, sheets: sheets)
        let cues = play(scene, every: 0.4) { frame, time in
            #expect(frame.lamps.count <= Lamps.most && frame.veil >= 0 && frame.veil <= 1)
            #expect(frame.scenery.batches.allSatisfy { sets.union(scenery.sets(near: frame.view.camera.y)).contains($0.set) }, "at \(time)")
            // As many as the app keeps, in `Grounds.slots`.
            #expect(frame.map.grounds.count <= 24, "at \(time)")
            // The app's pages are bound once for each side of the figures.
            let front = frame.scenery.batches.map(\.inFront)
            #expect(front == front.sorted { !$0 && $1 }, "at \(time)")
            for part in frame.scenery.instances {
                #expect(part.origin.x.isFinite && part.origin.y.isFinite && part.axes.x.isFinite && part.opacity.isFinite && part.opacity >= 0 && part.opacity <= 1)
            }
            for figure in frame.figures { #expect(figure.mesh.vertices.allSatisfy { $0.position.x.isFinite && $0.position.y.isFinite }) }
        }
        #expect(!cues.isEmpty)
    }

    /// Everyone sees what matters, whatever the shape of the screen, and nobody sees past the sides of the mountain.
    @Test func everyShotFitsEveryScreen() {
        for screen in screens {
            for shot in [Shot(20, -2, 8, 7, up: 0.4), Shot(2, 5, 6, 9), Shot(20, 300, 14, 11)] {
                let (view, tile) = shot.camera(screen)
                #expect(view.reach.x * 2 >= shot.box.x - 0.001 && view.reach.y * 2 >= shot.box.y - 0.001)
                #expect(abs(view.reach.x * 2 * tile - screen.x) < 0.01)
                #expect(shot.middle.y - shot.box.y / 2 >= view.camera.y - view.reach.y - 0.001 && shot.middle.y + shot.box.y / 2 <= view.camera.y + view.reach.y + 0.001)
                #expect(view.camera.x - view.reach.x >= -0.001 || view.reach.x > 20)
            }
        }
    }

    /// Play goes on without a jump, both after watching and after skipping.
    @Test(arguments: [StoryScene.opening, .nursery, .credits], [false, true]) func theLastFrameIsTheGame(_ scene: StoryScene, skips: Bool) {
        for screen in screens {
            var player = player(scene)
            for _ in 0..<(130 * 60) where !player.isFinished {
                if skips, player.time > 2, player.canSkip { #expect(player.skip() == [.quiet(0.5)]) }
                _ = player.update(1.0 / 60)
            }
            let frame = player.frame(screen), play = Shot.play(game.player.position, screen).camera(screen)
            #expect(player.isFinished && frame.veil < 0.2)
            #expect(abs(frame.view.camera.x - play.view.camera.x) < 0.05 && abs(frame.view.camera.y - play.view.camera.y) < 0.05 && abs(frame.tile - play.tile) < 0.05)
        }
    }

    /// The colours of the sky too, whatever the weather is.
    @Test func theCreditsHaveTheSkyOfTheGame() throws {
        let skies = try JSONDecoder().decode(Skies.self, from: Data(contentsOf: parts.appending(path: "../skies.json")))
        for name in SkyName.allCases {
            var scenery = Scenery(game.world, sheets: sheets, skies: skies)
            scenery.show(SkyState(name), atOnce: true)
            var player = StoryPlayer(.credits, game, scenery, sheets: sheets)
            _ = player.update(2)
            let start = player.frame(screens[0])
            _ = player.skip()
            for _ in 0..<(5 * 60) where !player.isFinished { _ = player.update(1.0 / 60) }
            let end = player.frame(screens[0]), own = scenery.picture(game, end.view, time: end.time, blend: 1).sky
            #expect(player.isFinished && start.scenery.sky == own && end.scenery.sky == own, "\(name)")
        }
    }

    /// The message stays for as long as it is read, has room on every screen, and then the scroll rolls up.
    /// A way on that is offered must work, and the message must be there to read by then.
    @Test func goingOnIsOfferedWhenItWorks() {
        var player = player(.ending)
        while !player.isWaiting, player.time < 30 { _ = player.update(1.0 / 60) }
        #expect(player.isWaiting && player.frame(screens[0]).message != nil)
        _ = player.close()
        #expect(!player.isWaiting)
    }

    @Test func theMessageWaits() throws {
        for screen in screens {
            var player = player(.ending)
            #expect(player.canSkip && player.close() == [])
            _ = player.skip()
            for _ in 0..<90 { _ = player.update(1.0 / 60) }
            #expect(player.isWaiting && !player.canSkip)
            for _ in 0..<600 { _ = player.update(1.0 / 60) }
            let message = try #require(player.frame(screen).message)
            #expect(player.isWaiting)
            #expect(message.low.x >= 0 && message.low.y >= 0 && message.high.x <= screen.x && message.high.y <= screen.y)
            #expect(message.high.x - message.low.x > 180 && message.high.y - message.low.y > 150)
            _ = player.close()
            #expect(player.frame(screen).message != nil)
            for _ in 0..<240 { _ = player.update(1.0 / 60) }
            #expect(player.isFinished && player.frame(screen).message == nil)
        }
    }

    /// The way down never stops, never turns back, and keeps the spark that leads it in the picture.
    @Test(arguments: [UInt64(7), 21, 400]) func theCreditsFollowTheSpark(_ seed: UInt64) {
        let game = Game(world: World(seed: seed)), credits = Credits(game, Scenery(game.world, sheets: sheets), sheets)
        var last = credits.eye(at: 3)
        for i in 1...(575 * 6) {
            let time = 3 + Double(i) / 60
            let eye = credits.eye(at: time), step = (eye - last) * 60
            #expect(step.y >= 0 && step.y < 9 && abs(step.x) < 5, "at \(time): \(step)")
            last = eye
            guard i % 6 == 0 else { continue }
            for screen in screens {
                let view = credits.shot(at: time, screen).camera(screen).view, away = credits.spark(at: time) - view.camera
                #expect(abs(away.x) < view.reach.x && abs(away.y) < view.reach.y, "at \(time) on \(screen)")
            }
        }
    }

    /// Wherever the picture cuts to, everything there was asked for half a second before, also when she skips. The app loads it in that time.
    @Test(arguments: StoryScene.allCases) func noCutComesAsASurprise(_ scene: StoryScene) {
        for skipsAt in [Double.infinity, 1, 3, 10, 14, 30] {
            var player = player(scene), last: Float?, asked: [Float?] = [], cuts = 0
            while !player.isFinished, player.time < 125 {
                if player.time > skipsAt, player.canSkip { _ = player.skip() }
                if player.isWaiting { _ = player.close() }
                let row = player.frame(screens[0]).view.camera.y
                if let last, abs(row - last) > 12 {
                    cuts += 1
                    // A skip has half as long, behind the paper.
                    #expect(asked.suffix(skipsAt < player.time ? 4 : 10).allSatisfy { $0.map { abs($0 - row) < 12 } ?? false }, "\(scene) at \(player.time), skipped at \(skipsAt): \(row), \(asked.suffix(10))")
                }
                last = row
                asked.append(player.nextRow)
                _ = player.update(0.05)
            }
            if skipsAt == .infinity { #expect(cuts > 0 || [.family, .nursery].contains(scene)) }
        }
    }

    /// Everyone and every place is named, for long enough to be read, and never two cards at once.
    @Test(arguments: [false, true]) func theCreditsNameEveryoneSheHasFound(withFinn: Bool) {
        let cards = Credits.cards(withFinn: withFinn)
        #expect(zip(cards, cards.dropFirst()).allSatisfy { $0.end < $1.start })
        for (start, end, card) in cards {
            let letters = card.title.count + card.lines.joined().count
            #expect(end - start >= 1.4 + Double(letters) / 16, "\(card.title)")
        }
        let words = Set(cards.flatMap { [$0.card.title] + $0.card.lines })
        #expect(words.isSuperset(of: Place.allCases.map(\.name)) && words.isSuperset(of: Repair.allCases.map(\.signature)) && words.contains("Elara") && words.contains("Finn") == withFinn)
        #expect(Set(Repair.allCases.map(\.signature)).count == Repair.allCases.count && Repair.allCases.allSatisfy { $0.signature.first?.isUppercase == true && $0.signature.allSatisfy(\.isLetter) })
    }

    @Test func aLongStallDoesNotLoseSounds() {
        var player = player(.opening)
        #expect(player.update(15).count == 4)
    }

    @Test func aMomentStartsAndEndsOnTheGame() {
        let feet = Vec2(20.5, 61), friend = SIMD2<Float>(19.2, 61)
        for kind in [StoryMoment.Kind.arrival(.fireAndIce), .arrival(nil), .meeting(at: friend)] {
            for screen in screens {
                var moment = StoryMoment(kind), last = moment.camera(feet: feet, screen).tile
                let play = Shot.play(feet, screen).camera(screen)
                #expect(abs(last - play.tile) < 0.01)
                var most: Float = 0
                while !moment.isFinished {
                    moment.update(1.0 / 60)
                    let tile = moment.camera(feet: feet, screen).tile
                    #expect(abs(tile - last) < 2.2)
                    most = max(most, abs(tile - play.tile))
                    last = tile
                }
                #expect(abs(last - play.tile) < 0.01 && most > 8)
            }
        }
    }

    @Test func everyLayerHasItsSeal() {
        for layer in Layer.allCases + [nil] as [Layer?] { #expect(sheets[.story]!.parts[StoryMoment.seal(layer)] != nil) }
    }

    /// On the screen, under the display, and clear of the player in the middle.
    @Test func sealsCanBeRead() throws {
        for layer in Layer.allCases + [nil] as [Layer?] {
            let size = try #require(sheets[.story]?.parts[StoryMoment.seal(layer)]).size * StoryMoment.sealSize
            for screen in screens {
                let half = screen / 2, place = StoryMoment.sealPlace(half, height: size.y)
                let low = place - size / 2, high = place + size / 2
                #expect(high.x <= half.x && high.y <= half.y && low.y >= -half.y + 120)
                // She reaches about 25 points to each side.
                #expect(low.x > 30)
            }
        }
    }
}
