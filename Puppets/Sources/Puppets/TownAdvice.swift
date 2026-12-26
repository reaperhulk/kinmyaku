import GameCore

/// What the street knows about tools and treasures, what it says to somebody who gets no further, and what it says to the
/// boy on her back.
enum TownAdvice {
    // MARK: Worth wanting

    /// What the next level of a tool would change. Nil when the tool is already the best there is.
    static func why(_ tool: Tool, after level: Int) -> String? {
        let all = switch tool {
        case .pickaxe: [
            "A better pickaxe gets through stone. Yours only likes earth and clay.",
            "You know the rock that rings and won't open? The next pickaxe has a word with it.",
            "The next pickaxe strikes right through a block and into the one behind it.",
            "The very oldest rock won't open for you yet. For the next pickaxe it will.",
            "The best pickaxe opens three blocks side by side. You could walk in with your elbows out."]
        case .lamp: [
            "A better lamp burns longer. Longer light, longer trips, and more to bring home.",
            "The next lamp shines farther. It's nice to see what you're about to step on.",
            "With the next lamp, gold glints at you from inside the rock. I'd save up for that one.",
            "With the next lamp you could stay down there right through lunch, and tea as well.",
            "The best lamp makes every ore wink at you through the rock. Every single one!"]
        case .pack: [
            "Six more pieces fit in the next pack. That's a lot fewer trips up and down.",
            "The next pack takes eight more pieces. That's eight more reasons to stay a bit longer.",
            "The next pack is clever. When it's full, it drops cheap ore to make room for the good.",
            "Twelve more pieces fit in the next pack. Bend your knees when you lift it.",
            "The best pack holds as much as a cart, and you don't have to feed it."]
        case .boots: [
            "Better boots jump higher and run quicker. You'd be home before your tea's cold.",
            "With the next boots you'd be up on ledges that you only look at now.",
            "The next boots hold on to a wall. You could hang there and have a think.",
            "The next boots have more spring and more hurry in them. I'd want a pair.",
            "Stamp down hard from high up in the best boots, and the ground breaks. Mind the flowers!"]
        }
        return all.indices.contains(level) ? all[level] : nil
    }

    /// Why somebody might look for a treasure, and in which part of the mountain. Where exactly, nobody knows.
    static func wish(_ treasure: Treasure) -> String {
        switch treasure {
        case .daruma: "A daruma rolled away into the Cedar Roots. Whoever keeps one gets up again after a fall."
        case .foxMask: "There's a fox mask hidden in the Cedar Roots. Animals hardly look up at one more fox."
        case .sunstone: "Sailors lost a sunstone down in the ice. It points at hidden things. I'd look for that first."
        case .hotSpringStone: "Somewhere in the ice is a stone that stays warm. Carry it, and a sore heart mends by itself."
        case .caravanKnot: "A caravan left its knot in the Rose City. It's good for one free rope home on every trip."
        case .masonsHammer: "The masons left a hammer in the Rose City. One tap, and the whole vein lets go."
        case .baobabGourd: "There's a gourd in the Red Earth. Copper and silver go in, and weigh nothing at all."
        case .everlastingWick: "They say one wick in the Red Earth never burns out. You'd always have a little light."
        case .stationWhistle: "Somebody dropped a station whistle by that sea. Blow it at a stop, and the lift takes your pack."
        case .mendedCup: "Something shines high up over the village, far above the roofs. Your rocket might get there."
        }
    }

    static let crackers: [(TownLines.Speaker, String)] = [
        (.one(.oldMiner), "Blast crackers? Light it and walk off. It won't hurt you, but what's overhead may come down."),
        (.child, "Is it a cracker? Does it go BANG? Can you do it now? Can you do it twice?"),
        (.anyone, "I heard a bang under my kitchen, and then somebody laughing. That was you, wasn't it?")]

    static let rocket: [(TownLines.Speaker, String)] = [
        (.keeper(.festivalHall), "Jump until you can't jump any more, then jump again and hold on! Then it goes WHOOSH!"),
        (.one(.oldMiner), "In my day, if you wanted to come up, you climbed. I'd have given my hat for that rocket."),
        (.child, "You FLEW! I saw your boots from underneath!"),
        (.anyone, "Somebody flew over my roof this morning. I waved. Was that you?")]

    // MARK: When things go wrong

    /// After she has fainted more than once.
    static func fainting(_ progress: Progress) -> String {
        if let house = [Repair.teahouse, .bathhouse, .herbGarden, .pagoda].first(where: progress.isAvailable) {
            return "They're hard on you down there. Mend \(house.spoken), and you'll go down with one more heart."
        }
        return "If it bites, swing first and walk on while it sees stars. You don't have to win. Just get past."
    }

    /// After her lamp has gone out more than once.
    static func darkness(_ progress: Progress) -> String {
        if !progress.repairs.contains(.lanterns) { return "In the dark again? Mend the lanterns, and your own lamp will burn longer, too." }
        if progress.canMake(.lamp) { return "In the dark again? Put your coins into a lamp next. The rest can wait for once." }
        return "When half your light is gone, turn round. Half to get there, and half to get home."
    }

    /// Said to somebody who has sold a few loads and found nothing new, with the surest way on first.
    static func whenStuck(_ progress: Progress) -> [String] {
        var all: [String] = []
        if let house = Repair.allCases.first(where: { progress.isAvailable($0) && $0.gold <= progress.gold }) {
            all.append("When nothing goes right, mend something. You have the gold for \(house.spoken).")
        }
        let tools = Tool.allCases.filter(progress.canMake)
        if let tool = tools.first(where: { progress.coins >= progress.price($0)! }) {
            all.append("The same rock every day? You have the coins for \(tool.spoken). That'll change things.")
        }
        if let layer = Layer.allCases.dropFirst().first(where: { !progress.reached.contains(LiftStop($0)) }), progress.level(.pickaxe) >= layer.rawValue - 1 {
            all.append("Don't dig wide. Dig down. It can't be so far to \(layer.spoken), and it's all new there.")
        }
        let reached = Layer.allCases.filter { $0 == .cedarRoots || progress.reached.contains(LiftStop($0)) }
        if let ability = Ability.allCases.first(where: { !progress.has($0) && reached.contains($0.layer) }) {
            all.append("Some caves won't let you in yet. Look for \(ability.spoken) first, in \(ability.layer.spoken).")
        }
        if progress.has(.sunstone) {
            all.append("Stand still and look at your sunstone. It knows about everything you've walked past.")
        } else if reached.contains(.fireAndIce) {
            all.append("If you don't know where to look, find the sunstone, down in the ice. After that, it looks for you.")
        }
        if progress.repairs.contains(.lift) { all.append("Take the lift, get out at a stop, and go sideways for once. Hardly anybody looks there.") }
        if progress.level(.boots) > 0 { all.append("Is there a ledge you gave up on? Go back to it. You've got better boots now.") }
        all.append("Nothing new down there? Go somewhere you haven't been. Even my hat turned up that way.")
        return all
    }

    // MARK: Finn

    /// Said to him, or about him, once he rides on her back. Never before, because nobody may give him away.
    static func toFinn(_ person: Townsperson) -> String {
        switch person {
        case .keeper(let repair):
            switch repair {
            case .lanterns: "He pointed at my lantern, and it went out. That was the wind. I think it was the wind."
            case .workshop: "That's a good knot in your carrying cloth. I wouldn't change it. Hello up there, little foreman."
            case .lift: "He can ring the bell. Once! All right, twice. That was five. It's fine, I love it."
            case .teahouse: "A small cup for the small one, dear. He blew on it before I could tell him to."
            case .bathhouse: "Small boots by the door, please! Oh, he's got them on his hands. That's fine, too."
            case .forge: "He waved at my fire, and it jumped up. It never does that for me."
            case .stampOffice: "I let him stamp one envelope. He stamped the table, the cat and me. All very straight."
            case .assayOffice: "I asked him to stand on the scale. He told it to obey. I wrote down what it said."
            case .storehouse: "You carry him all day, down there and back up? And they say I'm the strong one."
            case .carpenter: "I'm making a stool. A very small one. It isn't for anyone. It has an F on it."
            case .toolmaker: "He looked at my sharpest blade and put both hands behind his back. That's a clever boy."
            case .herbGarden: "He picked me a weed and held it out so carefully. It's in my best pot now."
            case .observatory: "He pointed at a star. I looked, and it wasn't in my book. It is now."
            case .glassworks: "Piccolo! He breathed on my window and drew in it. I shall never wash that window."
            case .pottery: "There's a very small thumbprint in my wet clay. I'll fire it just the way it is."
            case .windmill: "One rice cake for you, and one for him. Oh, he's got yours. He's quick, that boy!"
            case .fishMarket: "HE SHOUTED BACK! Nobody ever shouts back! I LIKE HIM!"
            case .boathouse: "When he's had enough of mountains, I have a boat here with one very small oar."
            case .pagoda: "He told my bell to obey, and it rang. You will say it was the wind. I say nothing."
            case .festivalHall: "He hit my drum with both hands and one foot! That's how it should be done!"
            case .shrine: "He threw all my leaves in the air. I have never swept so little, or laughed so much."
            }
        case .neighbour(let one):
            switch one {
            case .shopkeeper: "He pays me in pebbles. I've got eleven now. No, they're not for sale."
            case .oldMiner: "Fifty years I dug with nobody on my back. You've got company. That beats any lamp."
            case .oilGirl: "He pointed at my oil can! He wants to help! He can start tomorrow! He can start now!"
            case .whittler: "I carved him a bird, and he told it to fly. It's still thinking about it."
            case .kendamaBoy: "I hold the stick, and he holds the ball. That's how you play it with two. We made it up."
            case .mother: "Listen to him up there, laughing at nothing. That's the best thing there is to laugh at."
            case .noodleCook: "I gave him one noodle. A very long one. He started an hour ago, and he's still going."
            case .bubbleGirl: "He popped all of them! Every one! I'm making more. He's waiting. Look at his finger!"
            case .painter: "I asked him to sit still, and he did, for one breath. That was enough. Look, it's him."
            case .teaSeller: "He has the eyes of somebody who will open every door there is. Good. Doors are for that."
            case .fiddler: "Play it slow, and he nods off on your shoulder. Play it fast, and we all have to dance."
            case .florist: "One flower behind his ear, and one behind yours. There. That's my whole day's work done."
            case .umbrellaMaker: "I've made an umbrella for two. One of the two is rather small, so there's room for a cake."
            }
        }
    }
}

extension Ability {
    /// The way people on the street say it.
    var spoken: String {
        switch self {
        case .springBoots: "the spring boots"
        case .grapple: "the hook and line"
        case .mirrorLamp: "the mirror lamp"
        case .divingBell: "the diving bell"
        case .umbrella: "the paper umbrella"
        }
    }
}
