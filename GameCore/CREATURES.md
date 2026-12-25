# Creatures

Fifteen animals, three for each layer. The rules are in `Sources/GameCore/Creatures.swift` and the drawings in `Puppets/Sources/Puppets/Creatures`. The mountain is the danger; the animals are company.

- They are placed from the seed with their own random numbers, so a mountain is the same with or without them. They are never saved: each visit starts them at home.
- Only those within 13 tiles across and 10 down of the player move.
- None lives in the first seven rows of a layer, near a vent or beside a hidden find.
- Five can hurt. Each gives a warning first, costs one heart at most, and is harmless again soon after.

| Layer | Animal | What it does | Can hurt |
|---|---|---|---|
| Cedar Roots | Wild piglet | Scrapes the ground for 0.85 s, charges for up to 1.5 s, then sits dazed for 1.5 s. Jump over it. | While charging |
| | Bat | Sleeps on the ceiling. Wakes, circles the cave and goes back to bed. | No |
| | Tanuki | Turns into a teapot with a leaf on top, forgets its tail, and peeks out. | No |
| Fire and Ice | Lava newt | Glows brighter for 1 s, is too hot to touch for 1.8 s, then cools. | While hot |
| | Penguin | Honks for 0.8 s, then slides on its belly and gives a shove. | No, it only pushes |
| | Arctic fox | Follows the lamp, sits, pounces into the snow, and skips away if crowded. | No |
| Rose City | Scorpion | Raises and rattles its tail for 0.9 s, then jabs once. | During the jab |
| | Scarab | Rolls a ball of clay. Tucks itself up like a jewel when startled. | No |
| | Jerboa | Hops about, and bounds away from the player. | No |
| Red Earth | Echidna | Curls up over 0.55 s, stays prickly for 3 s at most, then relaxes. | While curled up |
| | Frilled lizard | Opens its frill, then runs off on two legs. | No |
| | Meerkat | Whistles, dives into its burrow, and peeks out. | No |
| Edge of the Sea | Pufferfish | Blows itself up over 0.7 s, prickly until it lets the air out. | While blown up |
| | Seal | Circles swimmers, turns loops, and watches from the surface. | No |
| | Hermit crab | Hides behind its claw, knocks, and peeks. | No |

`Event.creature(kind, act, at:)` tells sounds and pictures what happened. The acts are `notice`, `act`, `settle` and `bump`. Sounds are called `creature_<kind>_<act>.wav`, in lower case, and one without a file is silent.

To look at one: `CreaturePreview` in `Puppets` writes frames for `Puppets/Tools/preview.py`, and with the word `film` it writes frames in the game's own picture for `Art/preview/preview.py`.
