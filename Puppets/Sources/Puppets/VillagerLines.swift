import GameCore

/// What each villager says. Every line is short enough for one speech bubble, and the player's character has no name.
public struct VillagerLines: Sendable {
    /// Pinned to the door of the building while it is broken. They wrote it before they left.
    public let note: String
    /// The first thing they say, when they step out of the mended door.
    public let thanks: String
    /// Said one after another, a new one on each visit. Some of them hint at what lies below.
    public let chat: [String]
    /// Said once the shrine is mended.
    public let ending: String

    /// The line for a visit, counted from 0.
    public func chat(visit: Int, isFinished: Bool) -> String {
        let all = isFinished ? [ending] + chat : chat
        return all[((visit % all.count) + all.count) % all.count]
    }
}

extension Repair {
    /// Which of the wordless voices speaks for them: elder, man, woman or child.
    public var voice: String {
        let look = self.look
        return look.face == .child ? "child" : look.wrinkles ? "elder" : look.lashes ? "woman" : "man"
    }

    public var lines: VillagerLines {
        switch self {
        // MARK: Cedar Roots
        case .lanterns: VillagerLines(
            note: "The lanterns went out one by one. I kept my pole, just in case. Hotaru",
            thanks: "They're lit! Look, all of them! I can do the whole street in one go!",
            chat: ["If you hear purring down there, stop and listen. Somebody small is asleep.",
                   "Your lamp doesn't last forever. I count mine. One, two, home!",
                   "I'm not scared of the dark. I just like it better with a light on."],
            ending: "I lit every lantern twice tonight. Once for the street and once for you.")
        case .workshop: VillagerLines(
            note: "Gone to look for my glasses. If found, please leave them on the bench. Genzo",
            thanks: "You mended it with gold? In the cracks, where all can see? Good. That's how it's done.",
            chat: ["If the rock rings and won't break, don't fight it. Bring me coins and we'll make a better pick.",
                   "A big round stone with nothing under it is a bad thing to stand beneath.",
                   "My glasses were on my nose. Don't tell Sayo."],
            ending: "Sixty years I've mended things. I never saw a finer mend than this village.")
        case .lift: VillagerLines(
            note: "Lift out of order. So sorry! Back as soon as the wheel turns. Riku",
            thanks: "Going down! Going up! I've waited ages to say that. Thank you!",
            chat: ["Reach a new place on foot once, and I can take you there every time after.",
                   "Cedar Roots, Fire and Ice, Rose City, Red Earth, Edge of the Sea. I know all the stops.",
                   "Some nights the rope hums, as if there's one more stop below the last."],
            ending: "Every stop, all the way down, and all the way home again. Best shift ever.")
        case .teahouse: VillagerLines(
            note: "The kettle is cold, but the key is under the pot. Rest here if you are tired. Ume",
            thanks: "There you are, dear. Sit. The first cup is always for the one who did the work.",
            chat: ["Five times I've heard a cat in the mountain, dear. Each time a little deeper.",
                   "Drink something warm before you go down. You'll be braver for it.",
                   "Come home when you're tired. The mountain will wait. It's very good at waiting."],
            ending: "I put out a cup for everyone tonight, and for once there were just enough.")

        // MARK: Fire and Ice
        case .bathhouse: VillagerLines(
            note: "No hot water, no bath. The spring is still down there somewhere. Tamaki",
            thanks: "Feel that steam! Leave your boots by the door. The big tub is yours tonight.",
            chat: ["The steam down there comes and goes like breath. Wait for it, and let it carry you up.",
                   "There's a grey cat who sits by my porch and thinks she's the owner. She may be right.",
                   "Sore arms? In you get. The water comes a long way just to help."],
            ending: "The spring's running gold at sunset. I've never been so proud of a bath.")
        case .forge: VillagerLines(
            note: "The fire is out. I took the hammer. It was too sad to leave. Tetsu",
            thanks: "Warm again. I may cry a bit. It's the smoke. It's not the smoke.",
            chat: ["Hard rock wants a hard edge. Bring me coins, and I'll fold the steel once more.",
                   "Somebody left a pair of boots down in the ice with springs in them. I wish I'd thought of it.",
                   "I made a very small bell for a very small cat. It's here, for when she wants it."],
            ending: "I put the fire low tonight. Nobody needs a pick tomorrow. Do you hear how quiet it is?")
        case .stampOffice: VillagerLines(
            note: "Post is delayed until further notice. I'm keeping every letter safe. Fumi",
            thanks: "Open for business! And you fixed the step into a ramp. You noticed. Thank you.",
            chat: ["Fifteen places sent a stamp, and all fifteen went missing in the mountain. Do look out.",
                   "Every stamp is a day somebody was happy a long way from home.",
                   "Wear one as a charm. They remember where they came from, and it helps."],
            ending: "One letter came back with no address. It only said 'home'. I knew where to bring it.")
        case .assayOffice: VillagerLines(
            note: "Closed. I weighed everything twice, and it came to nothing. Kinji",
            thanks: "Perfectly level. I have checked it twice. Forgive me, I will check once more.",
            chat: ["Copper and silver lie near the top. Purple stones start where the ice does.",
                   "Never sell the gold. It doesn't belong to a shop. It belongs in the cracks.",
                   "Pearls, in a mountain! Yet I have weighed one. Very far down, it must once have been sea."],
            ending: "I tried to weigh what you did for us. I shall need a bigger scale.")

        // MARK: Rose City
        case .storehouse: VillagerLines(
            note: "Took the rice so the mice wouldn't. Will bring it back, minus dinner. Daikichi",
            thanks: "Room for everything! Fill your pack and send it up. I'll carry it. I like carrying.",
            chat: ["Pack full, and far from home? Send it to me. One load on every trip.",
                   "Sand's sneaky. Take one bit away and the rest comes to see where it went.",
                   "I can lift two of these. Three, if somebody's watching. Are you watching?"],
            ending: "Shelves full, everybody fed, nothing left to carry. So I carried Hotaru round the square.")
        case .carpenter: VillagerLines(
            note: "Beams are sound. It just needs somebody to begin. Nao",
            thanks: "Listen to that. Not one creak! All right, one creak. That's for character.",
            chat: ["There's a hook and line lost among the rose stone. With that you could cross anything.",
                   "I made your pack a little deeper. Fill it up.",
                   "Dig yourself a way back before you dig yourself a way on. Same as with stairs."],
            ending: "I built a small swing behind the hall. It holds one grown-up, or a mother and a child.")
        case .toolmaker: VillagerLines(
            note: "Blades dull in an empty house. I have taken mine with me. Sayo",
            thanks: "Good light, a level floor, a clean stone. You understand what matters.",
            chat: ["Let the pick do the work. You only show it where to go.",
                   "The oldest rock lies at the very bottom. For that you'll need my best edge.",
                   "Genzo's glasses were on his nose again. I let him look for an hour."],
            ending: "This pick has gone deeper than any I ever made. I'd like to hang it up, if you'll let me.")
        case .herbGarden: VillagerLines(
            note: "Please water the mint if it rains too little. Please thank it if it doesn't. Midori",
            thanks: "Oh, it's all still here under the weeds. Plants are very patient with us.",
            chat: ["A leaf of this under your hat, and you'll come home on one more heart.",
                   "Cedar roots go down farther than anyone knows. Follow them, and you're never quite lost.",
                   "I found small footprints in the thyme. And smaller ones beside them, with toes."],
            ending: "The plum tree flowered in the night. It hasn't done that since I was a girl.")

        // MARK: Red Earth
        case .observatory: VillagerLines(
            note: "Too many clouds. I've gone up the next hill to try there. Subaru",
            thanks: "You can see everything from here. Even some things that are under the ground.",
            chat: ["I looked down the wrong end by mistake and saw the mountain. It has stars in it too.",
                   "There's a mirror in the red earth. Shine through it where the wall has no seam to dig.",
                   "I meant to go to bed. Then it was tomorrow."],
            ending: "There's a new star over the shrine. I wrote down when it came. It was when you did.")
        case .glassworks: VillagerLines(
            note: "Ciao for now! The oven is cold, and so am I. Livia",
            thanks: "Bellissimo! Come, come, look through this. The whole street is gold!",
            chat: ["Opals wait in the red earth. They have every colour, and they can't choose.",
                   "Glass is only sand that somebody believed in.",
                   "Breathe in, breathe out, turn. It works for glass, and for bad days."],
            ending: "I made one small lamp with all of our names inside. Yours is where the light goes.")
        case .pottery: VillagerLines(
            note: "Everything here is cracked. I couldn't throw any of it away. Haru",
            thanks: "You kept the pieces. Most people sweep them up. Thank you for keeping them.",
            chat: ["We fill a crack with gold so that nobody has to pretend it never broke.",
                   "Gold runs through every layer in thin veins. Someone was mending the mountain, too.",
                   "This one came out crooked. I like it best. Would you like a cup?"],
            ending: "The bowl is whole, and you can still see every crack. I think that's the best part.")
        case .windmill: VillagerLines(
            note: "No wind, no flour, no rice cakes. A dark day. Fuku",
            thanks: "She's turning! First rice cake's for you. Second one, too. Go on, you're thin!",
            chat: ["I put a spare wick in your pocket. If your lamp dies, it'll light by itself.",
                   "Steady now. Up, and down. Never hurry a hammer near somebody's thumbs.",
                   "If you find anybody small down there, tell them there are rice cakes."],
            ending: "I made three hundred rice cakes. There are nine left. It's been a wonderful party.")

        // MARK: Edge of the Sea
        case .fishMarket: VillagerLines(
            note: "NO FISH TODAY! NOR TOMORROW! Sorry for shouting. Namie",
            thanks: "FRESH FISH! Oh, I've missed that. FRESH FISH! Did I scare you? Sorry! Thank you!",
            chat: ["There's a whole sea under us! I can smell it when the lift comes up!",
                   "A pearl will pay for a week of anything. Look low, where it's wet.",
                   "That cat's had two mackerel today and told nobody. I'm telling you."],
            ending: "Free fish! For everyone! Only today! All right, tomorrow as well!")
        case .boathouse: VillagerLines(
            note: "A boat is only asleep when it's upside down. Wake her when you can. Tovo",
            thanks: "Hear how she sounds when you knock? Dry and tight. She'd carry you to Madagascar.",
            chat: ["There's a brass bell for breathing under the water, down at the edge of the sea.",
                   "Hold your breath and count. When half is gone, you turn round. Always half.",
                   "At home there are trees that look planted upside down. A stamp of them is lost below."],
            ending: "She floats! I named her after nobody, so that everyone could think it was them.")
        case .pagoda: VillagerLines(
            note: "The bells are resting. So shall I. Ring if you need me. Jakuen",
            thanks: "One clear note. Did you feel it in your feet? The mountain is ringing back.",
            chat: ["Below the last sea there is a hall with a great bowl in it. I have only dreamed it.",
                   "Find the cat in all five places, and a door will open where the roots are.",
                   "When you are lost, be still. Then you are only somewhere new."],
            ending: "Listen. No, there is nothing to hear. That is what it sounds like when all is well.")
        case .festivalHall: VillagerLines(
            note: "No drums, no dancing. I can't bear it. I've gone where there's music. Kanade",
            thanks: "Can I hit it now? Can I? Stand back!",
            chat: ["If you fall down there, listen for my drum. It'll bring you home with your pack full.",
                   "One more roof to mend after this one, and then we dance.",
                   "I'm keeping the beat slow until you're back. Then you'll hear something."],
            ending: "Everybody's dancing! Even Kinji! Come on, you're in the middle!")

        // MARK: The last
        case .shrine: VillagerLines(
            note: "Please forgive the leaves. I'll sweep again when the light comes back. Shizuka",
            thanks: "It was never the gold that held us together. It was somebody who came back to mend it.",
            chat: ["I sweep, and more leaves fall. I don't mind. It means the tree is alive.",
                   "There is a room by the roots with toys in it. Has somebody been found?",
                   "The vein shines all the way down. You did that, one crack at a time."],
            ending: "Come and sit a while. Nothing needs mending today.")
        }
    }
}
