import GameCore

/// What the street says about things that have happened. Two different people mention each thing, and then it is old news.
enum TownLines {
    enum Speaker: Sendable {
        case anyone, child, grownUp, elder
        case one(Neighbour), keeper(Repair)

        func fits(_ person: Townsperson) -> Bool {
            switch self {
            case .anyone: true
            case .child: person.voice == "child"
            case .grownUp: person.voice != "child"
            case .elder: person.voice == "elder"
            case .one(let neighbour): person == .neighbour(neighbour)
            case .keeper(let repair): person == .keeper(repair)
            }
        }
    }

    static func tone(_ news: TownTalk.News) -> String {
        switch news {
        case .fainted, .lampOut, .packFull, .tooHard: "ask"
        case .mended, .bought, .kept, .crackers, .rocket: "laugh"
        case .ore, .find, .reached, .lantern, .gate: "wonder"
        }
    }

    static func hint(_ ability: Ability) -> String {
        switch ability {
        case .springBoots: "They say there are boots in the ice that jump twice. I'd need somebody to hold my hat."
        case .grapple: "Somebody lost a hook and line in the Rose City. It would carry you over anything."
        case .mirrorLamp: "Walls with a seal on them won't dig. There's a mirror in the Red Earth that they listen to."
        case .divingBell: "There's a bell at the Edge of the Sea that holds enough air for a whole afternoon."
        case .umbrella: "A paper umbrella blew down among the Cedar Roots. Hold it open, and you'd land like a leaf."
        }
    }

    /// The first that fits whoever is asked, so those with their own words for it come first.
    static func about(_ news: TownTalk.News) -> [(Speaker, String)] {
        switch news {
        case .ore(let ore): about(ore)
        case .find(let find): about(find)
        case .mended(let repair): about(repair)
        case .reached(let stop): about(stop)
        case .bought(let tool): about(tool)
        case .kept(let promise): about(promise)
        case .lantern: [
            (.keeper(.pagoda), "A stone lantern doesn't hurry. It has waited a hundred years, and it is not even cross."),
            (.child, "There's light coming up through the cracks in the street! I put my nose on it!"),
            (.anyone, "A light's burning under the street. I thought it was the moon, looking the wrong way up.")]
        case .gate(let place): about(place)
        case .crackers: TownAdvice.crackers
        case .rocket: TownAdvice.rocket
        case .fainted: [
            (.one(.oldMiner), "You nodded off down there. Half the ore stays behind when that happens. The gold never does."),
            (.child, "You came home asleep! I've done that. Were you carried?"),
            (.keeper(.teahouse), "Sit down, dear. Nobody goes anywhere until that cup is empty."),
            (.grownUp, "You gave us a fright. Next time come up a little sooner, will you?")]
        case .lampOut: [
            (.keeper(.lanterns), "Your lamp went out? I hate that. Count to a hundred, and then start walking home."),
            (.one(.shopkeeper), "In the dark, were you? I have a lamp here that burns much longer."),
            (.anyone, "Your lamp went out, I hear. I'd have sat down and sung until somebody came.")]
        case .packFull: [
            (.one(.shopkeeper), "Pack full to the top? What a lovely problem. I sell bigger ones."),
            (.keeper(.storehouse), "A full pack! That's the best kind of heavy."),
            (.anyone, "You rattled all the way down the street. Go and sell some of that!")]
        case .tooHard: [
            (.one(.shopkeeper), "Rock that rings wants a better pickaxe. Wouldn't you know it, I sell those."),
            (.one(.oldMiner), "If it rings, go round it. Come back when you've a better pick, and it'll remember you."),
            (.keeper(.toolmaker), "Some rock laughs at a dull edge. It won't laugh at mine.")]
        }
    }

    /// What somebody still thinks about after their letter has come.
    static func memory(_ letter: Letter) -> String {
        switch letter {
        case .teahouse: "I've put his letter by the kettle, dear. When it rains I pour one cup more."
        case .forge: "See the nail over the door? Nothing hangs on it. It's too good for that."
        case .carpenter: "I say thank you to beams now, too. When nobody's in the room."
        case .glassworks: "I've started another lamp for Nonna's window. A bigger one. For bigger boats!"
        case .boathouse: "I marked the height of my tree on the wall. Then I had to go and get a ladder."
        }
    }

    private static func about(_ promise: Promise) -> [(Speaker, String)] {
        switch promise {
        case .lanterns: [
            (.one(.whittler), "So the old path is lit again. I carved my first bird down there, on the third step."),
            (.child, "Hotaru says you did all five! I only believe three. All right, four."),
            (.anyone, "Hotaru's told everybody about the lanterns. Twice. Every time, there's more jumping in it.")]
        case .letters: [
            (.one(.oldMiner), "Five letters, out of all that rock. I once lost a boot down there and never saw it again."),
            (.keeper(.teahouse), "Fumi came in for tea and sat a whole hour, dear. That never happened while they were lost."),
            (.anyone, "All the post has come at last. You can tell. Everybody's reading while they walk.")]
        case .spring: [
            (.one(.noodleCook), "No noodles in the bath, says the sign. One time! It was one time."),
            (.child, "There are monkeys in the bath! One of them has a towel on its head. I want a towel on my head."),
            (.anyone, "Tamaki's stopped carrying buckets. I've never seen anybody stand still so happily.")]
        case .tide: [
            (.keeper(.fishMarket), "THERE'S A LIGHT OUT ON THE ROCKS! Sorry! There's a light out on the rocks."),
            (.one(.fiddler), "Tovo told me about the cave. Then again. It was a better story the second time."),
            (.anyone, "Tovo's been humming since you came back from that cave. It's a very deep hum.")]
        case .kiln: [
            (.keeper(.forge), "Four rooms from one fire. I went down to look, and stayed until my tea was cold."),
            (.child, "Haru let me put a cup in the big kiln! It has ears. It's a rabbit cup."),
            (.anyone, "Haru whispers good morning to that kiln. Yesterday I heard it crackle back.")]
        case .bells: [
            (.one(.fiddler), "I heard the bells answer. I've been trying to play it since. It's all in the waiting."),
            (.child, "Did a mountain just go DONG? Did you do that? Can you do it again?"),
            (.anyone, "Jakuen smiled this morning. I know! I went and told everybody.")]
        case .kites: [
            (.one(.kendamaBoy), "Five kites! The red one looked at me. It did! Kites can look."),
            (.child, "I want to be a kite. I'd only come down for noodles."),
            (.anyone, "There are kites over the windmill again. I walked into a post, looking up.")]
        case .garden: [
            (.one(.oldMiner), "Sunlight, that far down? In my day we had to imagine it."),
            (.child, "Midori says a tree woke up. Do trees snore? I'm going to go and listen to one."),
            (.anyone, "The whole street smells of almond blossom, and there isn't an almond tree in it.")]
        }
    }

    private static func about(_ place: SidePlace) -> [(Speaker, String)] {
        switch place {
        case .lanternPath: [
            (.keeper(.pottery), "A hall, with the great bowl painted on its wall? I should like to go and be quiet there."),
            (.one(.oldMiner), "Those boards slid open? I leaned on them for years. I thought they were a wall."),
            (.anyone, "They say there's a painted hall under us. All this time we were walking on its roof.")]
        case .hotSpring: [
            (.one(.oldMiner), "I can hear water under the street again. I thought it was my knees."),
            (.anyone, "There's steam coming up between the paving stones. Warm feet, all the way home!")]
        case .tideCave: [
            (.elder, "My grandmother lit that lamp, for my grandfather. He came home. He'd forgotten the fish."),
            (.anyone, "There's a lamp in the cave by the harbour again. The boats are all pointing at it.")]
        case .climbingKiln: [
            (.one(.whittler), "There's smoke on the hill again. Good smoke. You can tell by the smell."),
            (.anyone, "A whole shelf of cracked pots, and nobody threw one away? I'd like to see that shelf.")]
        case .walledGarden: [
            (.keeper(.observatory), "Mirrors, handing the light along? That's a telescope that somebody planted. I must see it."),
            (.anyone, "There are petals coming out of the drain by the herb garden. White ones. I kept one.")]
        case .bellHall: [
            (.one(.fiddler), "Five notes, coming up through the street! I had to sit down and write them on my sleeve."),
            (.elder, "The ground hummed last night. My mother used to say that's the mountain, asleep and happy."),
            (.anyone, "All my cups were ringing on the shelf today. Very softly. In tune, I think.")]
        case .windyPeak: [
            (.keeper(.boathouse), "You let the wind carry you? Hm. That's sailing. You've gone sailing without a boat."),
            (.anyone, "Somebody saw a miner fly past the peak this morning. I said, that'll be ours.")]
        // Nobody knows about it.
        case .finnsDoors: []
        }
    }

    private static func about(_ ore: Ore) -> [(Speaker, String)] {
        switch ore {
        case .copper: [
            (.one(.shopkeeper), "Your first copper! It isn't worth much, but it's how everybody starts."),
            (.one(.oldMiner), "Copper. I still have my first piece. I use it to hold the door."),
            (.child, "It's orange! Is it treasure? It looks like treasure.")]
        case .silver: [
            (.one(.shopkeeper), "Silver! Now we're talking. That's worth nearly three coppers."),
            (.keeper(.assayOffice), "Silver, and quite pure. I weighed it with my eyes. I shall do it properly later."),
            (.anyone, "I saw something silver in your pack. It suits you.")]
        case .amethyst: [
            (.one(.shopkeeper), "An amethyst! Hold on, I have to sit down. No, I have to stand up. Forty coins!"),
            (.child, "It's purple! Purple ones are the best ones. Everybody knows that."),
            (.one(.painter), "That purple! May I just look at it for an hour?")]
        case .opal: [
            (.keeper(.glassworks), "An opal! It has every colour. I've tried for years to make glass do that."),
            (.one(.shopkeeper), "An opal. I've only ever seen one in a book, and the book was wrong. It's nicer."),
            (.anyone, "Is that an opal? It looks like a morning that somebody folded up small.")]
        case .pearl: [
            (.keeper(.fishMarket), "A PEARL! Sorry! A pearl! From under MY fish!"),
            (.one(.shopkeeper), "A pearl. I'm going to need more coins. I'm going to need a bigger table."),
            (.elder, "Pearls begin as something that hurts, you know. Then somebody is patient with it.")]
        case .gold: [
            (.one(.whittler), "You've found gold. Keep that safe. It's what holds a village together, and I mean that plainly."),
            (.one(.oilGirl), "That's gold! That's what the lift eats! Well, it's what the lift needs."),
            (.one(.shopkeeper), "I can't buy that from you, and I wouldn't. Take it to one of the broken doors.")]
        }
    }

    private static func about(_ find: Find) -> [(Speaker, String)] {
        switch find {
        case .elara(let layer):
            switch layer {
            case .cedarRoots: [
                (.child, "You found a cat! Can I hold her? Only if she wants to. She doesn't want to."),
                (.anyone, "A grey cat came home in your basket and got out as if she'd only been shopping.")]
            case .fireAndIce: [
                (.keeper(.workshop), "She's back by my door, with frost on her whiskers. I think she's sitting on my glasses."),
                (.anyone, "Asleep on the ice, was she? That cat has a stove inside.")]
            case .roseCity: [
                (.keeper(.shrine), "There were pink paw prints on the shrine steps. I haven't swept those."),
                (.anyone, "There's pink sand all down the street, in very small paw prints.")]
            case .redEarth: [
                (.child, "She's got red socks! All four! Did you put them on her?"),
                (.anyone, "Red paw prints, all the way down the street. She's been travelling again.")]
            case .edgeOfTheSea: [
                (.keeper(.fishMarket), "She smells of MY kind of place! Come here, cat! No? All right! Later!"),
                (.anyone, "That cat smells of the sea, and she's told nobody why.")]
            }
        case .finn: [
            (.one(.kendamaBoy), "Can he come out and play? I'll let him have first go. Second go."),
            (.keeper(.windmill), "He's had two rice cakes already, and one in each pocket. I like that boy!"),
            (.one(.shopkeeper), "He pointed at my jar and said 'obey'. I opened it at once. I didn't even think."),
            (.keeper(.stampOffice), "He told a parcel to obey. It did, in the end. He had both feet against it."),
            (.elder, "He has your way of walking. Did you know that?"),
            (.anyone, "All that time down there, and he came up laughing. I had something in my eye.")]
        case .pebble: [
            (.child, "That's a really good pebble. You can tell because it's flat on one side."),
            (.elder, "Somebody gave you that. It shows in the way you're holding it."),
            (.anyone, "I've sold gold that nobody looked at the way you look at that pebble.")]
        case .keepsake: [
            (.one(.shopkeeper), "He showed me what was in the jar. I offered him two coins. He wants to keep it."),
            (.child, "He's got a treasure and he won't say what! He can't say what. He just holds it up!"),
            (.elder, "Small people find small things. We walk right over them, with our long legs."),
            (.anyone, "What's he got in his hand there? No, no. He can keep it. I only wanted to look.")]
        case .letter: [
            (.keeper(.stampOffice), "You found one! Don't give it to me. Give it to the name on the front."),
            (.child, "Is that a real letter? With a real seal? Who's it for? Is it for me?"),
            (.elder, "Old paper has a smell of its own. Somebody meant every word of that, I should think."),
            (.anyone, "A lost letter? Somebody on this street is going to need a chair.")]
        case .ability(let ability):
            switch ability {
            case .springBoots: [
                (.child, "Your boots go boing! Do it again! Do it twice!"),
                (.anyone, "You came down a good while after you went up. Jump once more in the air, was that it?")]
            case .grapple: [
                (.keeper(.carpenter), "There's my hook! Throw it at good rock, hold on, and let it do the pulling."),
                (.anyone, "A hook and line! I'd only catch my own hat.")]
            case .mirrorLamp: [
                (.keeper(.observatory), "A mirror like that wants to be pointed at something. Try a wall with a seal on it."),
                (.anyone, "Hold that light on a sealed wall and wait a moment. My grandmother swore by it.")]
            case .divingBell: [
                (.keeper(.boathouse), "That's the bell! Now you can stay under as long as you like. Mind the time, though."),
                (.anyone, "So you can breathe down there now? Say hello to the fish from me.")]
            case .umbrella: [
                (.one(.umbrellaMaker), "That's one of mine! Hold it open as you fall, and the air will carry you."),
                (.child, "You float! Can I have a go? I'm very light. I'd go all the way to the moon."),
                (.anyone, "An umbrella, down a mine? Well, you do come down slower than you used to.")]
            }
        case .treasure(let treasure): about(treasure)
        case .stamp(let place): about(place)
        }
    }

    private static func about(_ treasure: Treasure) -> [(Speaker, String)] {
        switch treasure {
        case .daruma: [
            (.elder, "Fall seven times, stand up eight. That little fellow taught me to count."),
            (.anyone, "A daruma! Push him over, and up he gets. They say it rubs off.")]
        case .foxMask: [
            (.child, "Is that a fox mask? I didn't see you. I thought you were a fox."),
            (.anyone, "Wear that fox's face down there, and half of what bites won't look up.")]
        case .sunstone: [
            (.keeper(.observatory), "A sunstone! Sailors steered by those. Follow where it sparkles."),
            (.anyone, "That stone sparkles all to one side. I'd go and see what's over there.")]
        case .hotSpringStone: [
            (.keeper(.bathhouse), "That stone's still warm from the spring! Keep it close, and aches don't last."),
            (.anyone, "Is that a warm stone in your pocket? No wonder you look so well.")]
        case .caravanKnot: [
            (.one(.teaSeller), "A caravan knot! Whoever ties one always gets home. Once a trip, mind."),
            (.anyone, "That's a clever knot. One tug on each trip, and home you come, for nothing.")]
        case .masonsHammer: [
            (.keeper(.carpenter), "A mason's hammer. Hit one piece of ore, and all its neighbours let go."),
            (.anyone, "One tap, and the whole vein comes down? I'd wear a hat.")]
        case .baobabGourd: [
            (.keeper(.storehouse), "Copper and silver go in that gourd and weigh nothing. I've checked. Twice."),
            (.anyone, "All that copper in one gourd? It's bigger inside than my kitchen.")]
        case .everlastingWick: [
            (.keeper(.lanterns), "It still glows when the lamp's gone out? I have so many questions for that wick."),
            (.anyone, "So it never goes quite dark for you now. I like to think of that.")]
        case .stationWhistle: [
            (.one(.oilGirl), "A real station whistle! Blow it where the lift stops, and it'll take your pack!"),
            (.anyone, "I heard a whistle under the street, and then your coins came up by themselves.")]
        case .mendedCup: [
            (.keeper(.pottery), "That cup hung over us for years, broken. Now there's room for one more charm."),
            (.anyone, "You flew up there for a cup? Well, it's a very good cup.")]
        }
    }

    private static func about(_ place: Place) -> [(Speaker, String)] {
        let lines: [(Speaker, String)] = switch place {
        case .japan: [(.anyone, "A stamp from right here! All it had to do was go down and come up again.")]
        case .iceland: [(.anyone, "Iceland! The ground there breathes steam, they say, and nobody minds.")]
        case .antarctica: [(.anyone, "A stamp from Antarctica. The penguins must have stood in line for it.")]
        case .jordan: [(.anyone, "Jordan. There's a whole city there, cut out of one rose-red rock.")]
        case .egypt: [(.anyone, "Egypt! They wanted mountains, so they built some.")]
        case .morocco: [(.one(.teaSeller), "Morocco! That's my street! Well, it's the street next to my street."), (.anyone, "Morocco. You can nearly smell the oranges.")]
        case .australia: [(.anyone, "Australia. Everything hops there, I'm told. Even the post.")]
        case .madagascar: [(.keeper(.boathouse), "Madagascar! I know that tree. I fell out of that tree."), (.anyone, "Madagascar. Those trees look planted upside down. I'd like to see that.")]
        case .botswana: [(.anyone, "Botswana. The elephants there cross whole rivers with only their noses out.")]
        case .tanzania: [(.anyone, "Tanzania. Snow at the top, lions at the bottom. That's a proper mountain.")]
        case .ireland: [(.one(.fiddler), "Ireland! Careful with that stamp. If you tilt it, it rains."), (.anyone, "All those greens on one small stamp. That must be Ireland.")]
        case .scotland: [(.one(.fiddler), "Scotland! They play the pipes there. We forgive them."), (.anyone, "Scotland. There's something in that lake. The stamp won't say what.")]
        case .rapaNui: [(.anyone, "Rapa Nui. All those stone faces, and not one will say how they got there.")]
        case .chile: [(.anyone, "Chile! It's so long and thin that it only just fits on a stamp.")]
        case .italy: [(.keeper(.glassworks), "Italia! My nonna licked a thousand of these. She said it was the only dull part."), (.anyone, "Italy. I'd like to sit down there and be brought things.")]
        }
        return [(.keeper(.stampOffice), "You found \(place.spoken)! I've put it where the light falls on it.")] + lines
    }

    private static func about(_ stop: LiftStop) -> [(Speaker, String)] {
        switch stop {
        case .fireAndIce: [
            (.one(.oldMiner), "Fire and Ice. In fifty years I got that far twice. Did the steam lift you, too?"),
            (.anyone, "You've got soot on one sleeve and frost on the other. So it's true what they say.")]
        case .roseCity: [
            (.one(.oldMiner), "The Rose City? Then you've been deeper than I ever was. Tell me. Tell me slowly."),
            (.anyone, "There's pink dust in your hair. Is it as lovely as they say, down there?")]
        case .redEarth: [
            (.one(.whittler), "Red Earth. My father used to tell me about it. I thought he'd made it up."),
            (.anyone, "You're red up to the knees! Mind the clean street. No, don't. It looks nice.")]
        case .edgeOfTheSea: [
            (.keeper(.boathouse), "You heard waves? Under a mountain? I'm going to need a longer rope for my boat."),
            (.anyone, "You smell of salt. There can't be a sea down there. Can there?")]
        case .seam: [
            (.keeper(.pagoda), "So the hall is real. I'm glad. I was tired of being the only one who had seen it."),
            (.anyone, "You're shining a little. Just at the edges. What did you find down there?")]
        case .village: []
        default: [
            (.one(.oilGirl), "You got to another stop! That's one more bell for the lift to ring."),
            (.one(.oldMiner), "Halfway down a place is the best spot for lunch. You can be proud and hungry at once.")]
        }
    }

    private static func about(_ tool: Tool) -> [(Speaker, String)] {
        switch tool {
        case .pickaxe: [
            (.one(.shopkeeper), "Go and hit something with it! Not here. Down there."),
            (.one(.oldMiner), "New pick? Let me hold it. Oh, that's nice. All right, take it back. Quickly."),
            (.anyone, "Is that a new pickaxe? You're holding it like somebody with plans.")]
        case .lamp: [
            (.keeper(.lanterns), "Your lamp's brighter than mine now. It's fine. I've got more of them."),
            (.anyone, "I saw your lamp from the other end of the street. The moon looked worried.")]
        case .pack: [
            (.keeper(.storehouse), "Look at that pack! I could carry it for you. Or you. Or both."),
            (.anyone, "That's a big pack. You look like a house with legs.")]
        case .boots: [
            (.child, "New boots! Mine have a hole. It's a good hole."),
            (.anyone, "Those are fine boots. You bounced past me twice before I could say so.")]
        }
    }

    /// Said by somebody other than the one who came home.
    private static func about(_ repair: Repair) -> [(Speaker, String)] {
        switch repair {
        case .lanterns: [
            (.one(.whittler), "I can see my own feet again. They've got older."),
            (.anyone, "I'd forgotten what the street looks like at night. There's more of it than I thought.")]
        case .workshop: [
            (.one(.shopkeeper), "Genzo's back! He makes them, I sell them. I can get you better things now."),
            (.anyone, "Genzo's hammering again. I never thought I'd miss being woken up.")]
        case .lift: [
            (.one(.oilGirl), "It moved! That was my oil! And your gold. But mostly my oil!"),
            (.one(.oldMiner), "Down and up in the time it takes to finish my tea. In my day it took all my tea."),
            (.anyone, "I heard the lift bell! I ran out in my socks.")]
        case .teahouse: [
            (.one(.oldMiner), "Ume's kettle is on. That means I can stop pretending to like mine."),
            (.anyone, "Did you see the steam from the teahouse? That's the village breathing.")]
        case .bathhouse: [
            (.one(.oldMiner), "Fifty years of dust, and I left it all in one bath. Tamaki had to change the water twice."),
            (.anyone, "There's hot water! I've been in twice today. I may live there now.")]
        case .forge: [
            (.child, "The big man at the forge cried on my hand. He said sorry to my hand."),
            (.anyone, "Tetsu's fire is lit. The whole street has warm knees.")]
        case .stampOffice: [
            (.one(.shopkeeper), "I got a letter! It's a bill. But it's a letter!"),
            (.anyone, "Fumi kept my letter for me the whole time. It says to bring a coat.")]
        case .assayOffice: [
            (.one(.shopkeeper), "Kinji's checked my scales. It turns out I owe you a bit more for everything."),
            (.anyone, "Kinji weighed my hat. He wouldn't say why.")]
        case .storehouse: [
            (.one(.noodleCook), "Flour! Real flour! Daikichi brought six sacks. In one go!"),
            (.anyone, "Daikichi's back, and the shelves are full. He carried the shelves in, too.")]
        case .carpenter: [
            (.one(.whittler), "Nao gave me her offcuts. That's forty birds, if I live."),
            (.anyone, "Nao fixed my door before I'd finished telling her about it.")]
        case .toolmaker: [
            (.keeper(.workshop), "Sayo's back. She looked at my bench and said nothing. That's high praise."),
            (.anyone, "Sayo sharpened my kitchen knife. Now I'm a little afraid of it.")]
        case .herbGarden: [
            (.keeper(.teahouse), "Midori has mint again, dear. I've waited two winters to say that."),
            (.anyone, "The whole street smells of thyme. I sneezed, and somebody clapped.")]
        case .observatory: [
            (.child, "Subaru let me look! The moon has HOLES in it!"),
            (.anyone, "Subaru says there's a star right above us. I said there always was.")]
        case .glassworks: [
            (.keeper(.lanterns), "Livia made me new glass for the lanterns! They're blue now if you squint."),
            (.anyone, "I have a window again. I spent all morning looking out, and then looking in.")]
        case .pottery: [
            (.keeper(.teahouse), "Haru made me cups. No two are the same. That way nobody mixes them up."),
            (.anyone, "I took Haru my broken bowl. It came back with a gold line in it. Now it's my best one.")]
        case .windmill: [
            (.one(.kendamaBoy), "Fuku lets me stop the rice hammer! No, not with my hand! With a word!"),
            (.anyone, "The windmill's turning. I stood under it until my hat went.")]
        case .fishMarket: [
            (.anyone, "I can hear Namie from here. I could hear her from the last village, too."),
            (.elder, "Fish again, and somebody shouting about it. Now it's morning.")]
        case .boathouse: [
            (.one(.fiddler), "Tovo says his boat goes to Ireland and back. I told him there's no hurry."),
            (.anyone, "There are boats on the water again. I waved at all of them.")]
        case .pagoda: [
            (.keeper(.shrine), "The bell and I start at the same hour now. I sweep in time."),
            (.anyone, "The pagoda bell rang, and everybody stopped talking. Then everybody smiled.")]
        case .festivalHall: [
            (.one(.fiddler), "There's a hall! With a drum! I haven't slept since, and I don't mean to."),
            (.anyone, "Kanade says there'll be a festival. I've started dancing now, to save time.")]
        case .shrine: [
            (.anyone, "I looked at the shrine for a long time. The gold's the best part. It's where it was broken.")]
        }
    }
}

extension Place {
    var spoken: String {
        switch self {
        case .japan: "Japan"
        case .iceland: "Iceland"
        case .antarctica: "Antarctica"
        case .jordan: "Jordan"
        case .egypt: "Egypt"
        case .morocco: "Morocco"
        case .australia: "Australia"
        case .madagascar: "Madagascar"
        case .botswana: "Botswana"
        case .tanzania: "Tanzania"
        case .ireland: "Ireland"
        case .scotland: "Scotland"
        case .rapaNui: "Rapa Nui"
        case .chile: "Chile"
        case .italy: "Italy"
        }
    }
}
