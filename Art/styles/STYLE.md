# The look: a weathered Great Wave print

Reference: `greatwave.py` (picture: `look/styles/greatwave.png`). Drawings: `draw.py`, `sea.py`.
**Take the look of that print, never its subject.** The line, the inks, the flat colour, the paper and the wear come from
Hokusai. The great wave itself does not: no towering wave, no curling crest and no clawed foam on the sea, in any scene, screen, icon,
stamp, building or pattern. Water is calm: flat bands with long cut lines (`water` in `sea.py`). Where a picture needs
something large, use Fuji, hills, mist in long bars, clouds or sails. The small hands of foam (`claw`) are for splashes, waterfalls and dust only.
The ground follows the same rule: layers of earth fold in round bends or break into slabs that have slipped. They never pinch into sharp crests, and no
ground or wall carries wave scales (`heave` and `beds` in `Art/world/ground.py`).

Colours are sRGB. Sizes are in tiles (T); one tile is about 138 px on the 18 Pro Max.

## Light picks the ink
Take the brightest lamp at each point (not the sum), after shadows, as L from 0 to 1. L picks one of
four flat inks. The change is a hard cut about 0.012 wide, wobbled by slow noise (0.02) so it looks carved.

| | night, L < .055 | edge, < .19 | lit, < .46 | close |
|---|---|---|---|---|
| Soil | 1b3354 | 3a5672 | a5875c | cfb27c |
| Clay | 18305a | 355880 | b06a48 | d89a68 |
| Stone | 1c3c5e | 44708c | 8fa9a6 | cdcba8 |
| Hard rock | 1e2f5c | 46578a | 7d82a6 | b9b0bc |
| Cave wall, upper | 11223f | 294a70 | 8ba5a4 | dfca98 |
| Cave wall, lower | 102040 | 27456c | 7f9aa2 | d9c596 |
| Sprites, multiply by | .40 .50 .66 | .62 .70 .80 | .94 .92 .86 | 1.02 .99 .92 |

- Form is a second light lookup: shaded parts use L x 0.52 (cave wall 0.45), raised parts L x 1.7 + 0.01.
- People are only 75% tinted and ores 78%, so they stay readable in the dark. Glowing parts are not tinted.
- Where a crystal is the brightest light, multiply the ink by (.98, .84, 1.12).

## Line
- Dark blue 14284a, never black. Where L is below the first cut the line is lighter than the rock: 41658a.
- Opacity .60 in the dark, .92 in the light. Width 1.2 to 3.8 px, swelling slowly. Keep lines above 2 px where they move.
- Colour blocks sit 2 px right and 1 px down from the lines (sprites 2,1; people 1,1).
- The ground outline runs along distance 0, 2.2 to 4.4 px wide.

## Foam lip on cut edges
Inside the rock, along every edge with L above the second cut: circles of radius 5 to 15 px, about one each
15 px, centred 3 px inside the edge, drawn as one joined shape with a 1.5 px line round it.
Colour 9fb8b2, or paper ead9b0 above the third cut. A fresh cut can swell the circles and settle them back.

## Sky and dusk
Top to ground: 234a70 at 0, 3c6484 at .07, a9b2a0 at .24, dccda2 at .36, d6c79e at .55, 9ba59c at .74, 5f7a88 from .90.
Just under the ground line, mix in 6a6a68 (rock) or 4a6c88 (cave) by .55 x exp(-1.5 x depth in tiles).

## Wear
- Fixed to the world, so it scrolls with the rock: wood grain (3%), speckled thin ink and horizontal rubs that let
  paper (ead9b0) show through. Weaker on dark ink. Cut by 75% on people and lanterns.
- Fixed to the screen: paper fibre (3%), a few brown spots, yellowed edges (multiply by e6cc9c, 35% in the middle to 80% at the border).
- Nothing in the wear flickers or crawls. Movement comes from the scenery, not from the paper.

## Movement
Move shapes smoothly at full frame rate, and keep the line attached to its shape. Light cuts may slide and
wobble slowly as a lamp sways; do not flicker their level by more than about 4%.
