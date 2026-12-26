import GameCore

extension Neighbour {
    /// `thanks` is the first thing they say when they come to live here. The four who never left have one to begin with too.
    /// Nobody pins a note anywhere, so `note` is empty.
    public var lines: VillagerLines {
        switch self {
        // MARK: From the start
        case .shopkeeper: VillagerLines(
            thanks: "Somebody new! Come in, come in. Well, there's no in. Come up to the table.",
            chat: ["I never closed. Not one day. On the bad days I sold things to myself.",
                   "Every coin you've ever paid me has a dent in it. I like to know where it's been.",
                   "I sell rope, lamps, packs, boots and picks. Compliments are free.",
                   "Yasu says he'll pay on Friday. He hasn't told me which one."],
            ending: "I'm closed today! First time ever. I had to ask how you do it.")
        case .oldMiner: VillagerLines(
            thanks: "Sit down a minute. No? That's what I said, at your age.",
            chat: ["Fifty years I went down that hatch. It's the only door I know that opens on everything.",
                   "Dig wide and you'll find more. Dig straight and you'll find it sooner.",
                   "This tea's been cold since noon. I'm not drinking it. I'm looking at it.",
                   "If you hear something small and round in the dark, let it go by. It lives there."],
            ending: "I went down this morning, just to look. It shone all the way. I had to sit down.")
        case .oilGirl: VillagerLines(
            thanks: "I'm in charge of the lift! It doesn't go. But I'm in charge of it.",
            chat: ["One drop in the morning and one at night. That's what the book says. I can read half the book.",
                   "My brother drives the lift. I keep it alive. Those are different jobs.",
                   "I've counted the teeth on this wheel. Twenty-four. I have twenty-two.",
                   "One day I'll build a lift that goes sideways."],
            ending: "Riku let me drive! All the way down and up! I only rang the bell eleven times.")
        case .whittler: VillagerLines(
            thanks: "Good day to you. They all say there's nothing left here. I say, there's you.",
            chat: ["Every bird I carve looks a bit like someone. This one looks like the tax man.",
                   "A house remembers who lived in it. Mend it, and they feel it, wherever they are.",
                   "I've been carving a bird for each house that went dark. I hope to give them all away.",
                   "I stayed for the view. Then I noticed that the view was mostly people."],
            ending: "That's the last bird given away. Now I'll have to learn to carve something else.")

        // MARK: Later
        case .kendamaBoy: VillagerLines(
            thanks: "We saw the lanterns from the hill! Mum said it's only two lights. I said two is loads!",
            chat: ["Watch this. No, wait. Watch THIS. All right, that one didn't count.",
                   "My record's nineteen. It was twenty, but nobody saw.",
                   "You have to bend your knees. It's all knees. Is digging all knees?",
                   "Hotaru says I can't catch it in the dark. I can. I just can't find it after."],
            ending: "A hundred! A hundred in a row! Everybody saw! Did you see?")
        case .mother: VillagerLines(
            thanks: "We heard there was light here again. The little one slept all the way.",
            chat: ["Shh. No, don't worry. You could drop an anvil. It's silence that wakes this one.",
                   "I carry one small person all day. You carry half a mountain. We both need a bath.",
                   "She laughs at the paper windmill. She laughs at Kinji, too. He's very pleased.",
                   "I hum the same tune every night. I think the mountain knows it by now."],
            ending: "She said her first word tonight. It was 'gold'. I'm telling everyone it was 'mama'.")
        case .noodleCook: VillagerLines(
            thanks: "I followed the smell of nobody cooking. A whole street with no noodles! I came at once.",
            chat: ["One bowl before you go down, one when you come up. That's not advice. That's the law.",
                   "The secret's the water. It comes from deep down. You may have stood in my soup.",
                   "Slurp. If you don't slurp, I lie awake.",
                   "Daikichi eats four bowls. Then he helps me move the cart, so it works out."],
            ending: "All gone! Every noodle! I'm so happy that I'm going to sit down and eat a rice cake.")
        case .bubbleGirl: VillagerLines(
            thanks: "Hello. I came because there's room here for big ones.",
            chat: ["There's a tiny street in every bubble. You're in it, upside down.",
                   "They don't pop. They just go and look somewhere else.",
                   "I blew one down the hatch. Tell me if you see it.",
                   "Kota pokes them. I've decided to forgive him on Sunday."],
            ending: "I made one so big that everybody was in it.")
        case .painter: VillagerLines(
            thanks: "They told me it was a ruin. Nobody mentioned the light! I'm staying.",
            chat: ["I've painted that mountain two hundred times. It has never once sat still.",
                   "I ran out of blue in spring. If you find any down there, it's not stealing, it's art.",
                   "Look at a thing until you like it. Then start. That's all I know.",
                   "I put you in this one. You're the small brave dot."],
            ending: "I've put the brush away. Today I'm only going to look.")
        case .teaSeller: VillagerLines(
            thanks: "Marhaba! I followed the road to its end, and at the end there was tea to be made.",
            chat: ["Pour it from high up, and the tea wakes. Pour it from low down, and it only gets wet.",
                   "Three glasses. The first is gentle, the second is strong, and the third is sweet.",
                   "Ume makes tea like rain. I make tea like a market. We've agreed to disagree every day.",
                   "The desert taught me one thing. Whoever comes in from the dark gets a glass first."],
            ending: "Tonight Ume and I made one pot together. Nobody can agree what it tastes of. It's perfect.")
        case .fiddler: VillagerLines(
            thanks: "I came for one evening and missed the boat. On purpose, now I think of it.",
            chat: ["That was a sad one. It gets happy near the end, if you stay for it.",
                   "I play a bit louder when you're below. Sound goes down better than it comes up.",
                   "Kanade's drum and my fiddle had an argument. It had a very good tune.",
                   "It rains sideways where I'm from. You'd get on fine there."],
            ending: "I wrote you a tune. It hasn't a name, so it's yours, and it goes round and round.")
        case .florist: VillagerLines(
            thanks: "All these cracks in the wall, and nobody planted anything in them? Let me in!",
            chat: ["That's bellflower. It means thank you. I'm running low on it, because of you.",
                   "Everything here grew in soil you dug out. So, in a way, they're your flowers.",
                   "Midori talks to her plants. I sing to mine. Hers are politer.",
                   "Take the crooked one. It's had the most interesting life."],
            ending: "I've put a flower at every door. At yours I put the crooked one.")
        case .umbrellaMaker: VillagerLines(
            thanks: "A street where people stand about and talk! They'll be needing umbrellas.",
            chat: ["Forty ribs, one sheet of paper, and a good deal of patience.",
                   "I hold it up to the sun, and the holes tell me where they are.",
                   "An umbrella is a very small roof that comes with you.",
                   "I made one for the cat. She prefers to be under somebody else's."],
            ending: "Not a cloud in the sky, and everybody's carrying one. They only want to see them all open.")
        }
    }
}

extension Townsperson {
    public var lines: VillagerLines {
        switch self { case .keeper(let repair): repair.lines; case .neighbour(let one): one.lines }
    }
}
