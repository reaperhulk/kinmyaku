/// Everything that is said about promises, what the old letters say, and what the paintings tell.
/// Each line fits into one speech bubble, and the player's character has no name.
extension Promise {
    struct Words {
        let asks: [String]
        /// Said in turn while the promise is open. The first counts what is left.
        let left: @Sendable (Int) -> String
        let waits: [String]
        let thanks: [String]
    }

    /// The name of the promise, and what there is to do.
    public var title: String {
        switch self {
        case .lanterns: "Light on the old path"
        case .letters: "The lost post"
        case .spring: "Water for the bath"
        case .kiln: "Fire on the hill"
        case .tide: "Where the sea breathes"
        case .garden: "Light for the garden"
        case .bells: "What the bells say"
        case .kites: "Five kites"
        }
    }

    public var task: String {
        switch self {
        case .lanterns: "Light the five stone lanterns on the Lantern Path. The little stair is by the stream."
        case .letters: "Find the five lost letters, one in each part of the mountain, and bring each to its door."
        case .spring: "Let the old spring run down to the bath. Three plugs of clay hold it back."
        case .kiln: "Light the lowest hearth of the climbing kiln, and open every door above it for the fire."
        case .tide: "Go through the Tide Cave and light the lamp at its shrine. The water comes and goes."
        case .garden: "Turn the old mirrors in the walled garden with your pickaxe, until daylight reaches all four seeds."
        case .bells: "Listen in the Bell Hall below the pagoda, and ring the bells in the order in which they sang."
        case .kites: "Climb the Windy Peak and free all five kites. Jump into the wind. Your pickaxe turns its vanes."
        }
    }

    /// Joins the other talk of whoever asked, once the promise is kept.
    public var after: [String] {
        switch self {
        case .lanterns: ["I go down every evening now, just to say good night to them. Five times.",
                         "Everybody in the pictures brought a handful of clay. Even the small ones. I looked."]
        case .letters: ["Late isn't the same as lost. I've put that up over the counter."]
        case .spring: ["Old water, new steam. I've had eleven visitors today, and one of them was a cat."]
        case .kiln: ["The first pot out of it leans to the left. I've named it after Genzo."]
        case .tide: ["I dreamed I was in that cave last night. I fitted through the door. Very good dream."]
        case .garden: ["The almond's in flower, down there where nobody can see it. Isn't that lovely of it?",
                       "I bring it news from the street. It drops a petal when it's heard enough."]
        case .bells: ["The hall below sings one more note now, very low. I think that one is you.",
                      "I went down and rang the wrong bell on purpose. It forgave me at once."]
        case .kites: ["Look up! All five. The fish one's showing off, as usual. I bring it rice cakes. It never comes down.",
                      "I can tell the weather by them now. If I can't see them, it's foggy. If I can, it's kite weather."]
        }
    }

    var words: Words {
        switch self {
        case .lanterns: Words(
            asks: ["There's an old path under the street with five stone lanterns. All dark! Will you light them?",
                   "It's too steep for my pole, and Mio says I'm too small. I'm not. But will you?"],
            left: { "\($0 == 1 ? "One" : "\($0)") still dark down there. I can feel it. It's like an itch." },
            waits: ["The little stair by the stream. Mind the third step. It's not there.",
                    "Is it true there are pictures on the wall? Look at them slowly, and tell me everything."],
            thanks: ["All five! I saw it shine up through the cracks in the street! We did it. Well, you did."])
        case .letters: Words(
            asks: ["Five letters slid off my cart, down the hatch. One in each part of the mountain. Will you look?",
                   "I can roll to any door in this street. I can't roll down a mine. That part has to be you."],
            left: { $0 == 1 ? "One still missing. Somebody is waiting for it, and doesn't know it."
                            : "\($0) still missing. Somebody is waiting for each of them, and doesn't know it." },
            waits: ["Found one? Take it straight to the door. A letter shouldn't have to wait twice.",
                    "If nobody's home yet, keep it dry. They'll come. They always come for a letter."],
            thanks: ["All five delivered, some of them years late. Nobody complained. They only read them twice."])
        case .spring: Words(
            asks: ["The tub is warm, but the old spring in the rock has gone quiet. Could you let it run again?",
                   "My grandmother stopped it up with clay one winter, and then nobody remembered where."],
            left: { $0 == 1 ? "I can hear it trickling. One more, and it's here." : "Not a drop yet. There's still clay in the way, in \($0) places." },
            waits: ["Water's lazy. Give it a way down, and it'll do the rest by itself.",
                    "The stairs are between the glassworks and the herb garden. Follow the old channels down."],
            thanks: ["Hear that? That's a spring laughing. In you go, before somebody puts noodles in it."])
        case .kiln: Words(
            asks: ["There's a kiln that climbs the hill inside, one room above the other. Would you wake it with me?",
                   "The doors were shut with clay after the last firing. Nobody ever came back to open them."],
            left: { $0 == 4 ? "All four hearths are cold. Start at the bottom." : "\($0 == 1 ? "One hearth is" : "\($0) hearths are") still cold. Look for a door that's shut." },
            waits: ["Fire climbs, if every door above it is open. Start at the bottom.",
                    "Don't worry if something cracks. I'm the last person who'd mind."],
            thanks: ["It's breathing! One fire, and every room is warm. I never thought I'd see that."])
        case .tide: Words(
            asks: ["There's a cave where the tide goes in and out like breath. I'm too broad for the door. Go for me?",
                   "There's a lamp in there, at the far end. My father lit it once. I'd like it to burn again."],
            left: { _ in "The lamp's still dark? No hurry. It has waited since my father's day." },
            waits: ["Wait for the water to turn. It always turns. Low water to walk, high water to climb.",
                    "Take a big breath, and take your time. The sea isn't in a hurry."],
            thanks: ["You've been there and come back, and there's salt on your boots. Now you're a sailor."])
        case .garden: Words(
            asks: ["There's a garden behind my wall that forgot what daylight is. The seeds are only asleep.",
                   "Old mirrors stand down there. Knock one with your pickaxe, and it sends the light another way."],
            left: { $0 == 1 ? "One seed still sleeps. It'll be the big one. They always take the longest."
                            : "\($0) seeds still asleep. I've been humming to them through the wall." },
            waits: ["Light's like water, only in more of a hurry. See where it stops, and ask it to turn.",
                    "A bit of clay in the way? Dig it out. Light won't squeeze past, it's too polite."],
            thanks: ["Can you smell that? Almond blossom, under a mountain! Oh, you patient, patient thing. Both of you."])
        case .bells: Words(
            asks: ["There is a hall under this pagoda where the bells sing. They ask, and nobody answers.",
                   "I am too slow on the steps. Go and listen for me. Then ring what you heard."],
            left: { $0 == 1 ? "One song is still waiting for its answer. It is the longest. Good things are."
                            : "\($0) songs are waiting for an answer. They have time. So have we." },
            waits: ["Do not count the bells. Watch which one shines, and be the echo.",
                    "A wrong note is only a note that came early. The hall will sing it for you again."],
            thanks: ["I heard it through the floor. They asked, and somebody answered. That is all a bell wants."])
        case .kites: Words(
            asks: ["Five kites I made, one for each wind. Then came a sixth wind, and off they went, up the peak!",
                   "They're stuck in the trees up there. Would you? The wind helps. Jump, and it picks you right up."],
            left: { $0 == 1 ? "One more kite! I've got its string all wound up and ready." : "\($0) kites still up there. I can see their tails from here, if I stand on a rice barrel." },
            waits: ["There are two old vanes up there. Give one a good knock, and the wind goes the other way.",
                    "Don't climb. Let yourself be carried! It's how I feel about soup, too."],
            thanks: ["All five, right over my windmill! Oh, look at them dance. Here, and take a rice cake."])
        }
    }
}

extension Letter {
    /// The house that it is for, as on the card.
    public var address: String {
        switch self {
        case .teahouse: "the teahouse"
        case .forge: "the forge"
        case .carpenter: "the carpenter"
        case .glassworks: "the glassworks"
        case .boathouse: "the boathouse"
        }
    }

    /// What it says on the paper.
    public var text: String {
        switch self {
        case .teahouse: "I still owe you for one cup of tea. It was raining. You said, pay me when it stops."
        case .forge: "Master, I've made my first good nail. It's in the envelope. Please don't laugh at it."
        case .carpenter: "The roof you built has held through nine winters. The children say thank you to the beams."
        case .glassworks: "Your lamp is in our window. The boats steer by it now. Nonna says eat something."
        case .boathouse: "The tree you planted is taller than you now. We measure it, and we say your name."
        }
    }

    /// What whoever gets it says then.
    var reply: String {
        switch self {
        case .teahouse: "Forty years ago, dear, and it did stop. I'd have given him the second cup for nothing."
        case .forge: "Look at that. Straight as anything. I'm not laughing. Give me a minute."
        case .carpenter: "They thank the beams? Good. The beams did the work. I'm going to read that again."
        case .glassworks: "By my little lamp? The boats? Oh, Nonna. All right! I'm eating, I'm eating!"
        case .boathouse: "I put that one in with my own hands. It was as long as my thumb. Taller than me!"
        }
    }
}

extension SidePlace {
    /// Where the paintings are, from the top row down.
    public var paintings: [Cell] { Self.spots[self]! }
    private static let spots = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["P"])) })

    /// What each painting tells. Together they are the oldest story of the village.
    var tales: [[String]] {
        switch self {
        case .lanternPath: [
            ["Long ago the mountain shook, and every pot in the village broke with it."],
            ["Everybody brought a handful of clay. The oldest did, and the smallest."],
            ["They made one great bowl out of all of it, and carried it down together."],
            ["When it cracked, they mended it with gold, where all could see.",
             "And they left room for the next crack."],
        ]
        case .hotSpring: [
            ["Rules of the bath. Wash first. No running. No noodles.", "Monkeys may stay as long as they like."],
        ]
        case .tideCave: [
            ["When the water is out, walk. When the water is in, float. When you are tired, sit down here."],
            ["Everybody who came home from the sea lit this lamp, for whoever was still out there."],
        ]
        case .climbingKiln: [
            ["Everything that ever cracked in this kiln is on the shelf.", "We could not bring ourselves to throw it away."],
            ["The pots are in. The doors are shut. Whoever lights the fire next, begin at the bottom."],
        ]
        case .walledGarden: [
            ["The gardener's note: knock on a mirror, and it turns.", "Light goes straight on until it is asked not to."],
            ["Who planted this? Everybody brought one seed home from a journey, and forgot where they'd put it."],
            ["The almond came last, in somebody's coat pocket.", "It was planted on a birthday, and nobody remembers whose. It does."],
        ]
        case .bellHall: [
            ["The hall sings, and you sing it back. That is the whole of the rule.", "If you lose the tune, stand still. It comes round again."],
            ["Five friends hung five bells here, so that each could hear when another was coming home."],
            ["The bells crack too, in the cold. We mend them with gold.", "Then they sound a little lower, and kinder."],
        ]
        case .windyPeak: [
            ["From up here you can see the whole way you've come.", "It looks shorter than it was. It always does."],
            ["Halfway. The last wind has to stop for breath, and so may you.", "Whoever sat here before you left a cushion."],
            ["The wind up here lifts anybody who asks. Jump into it, and steer.", "Pull down, and it lets you go."],
        ]
        case .finnsDoors: [
            ["Somebody drew on the wall, very low down. A big one, a small one and a cat.", "All three of them are smiling."],
        ]
        }
    }
}
