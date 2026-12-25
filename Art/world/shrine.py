"""The shrine as it is mended bit by bit, and what comes to it. Usage: shrine.py PARTSDIR      writes PARTSDIR/Shrine

shrine_stage_1..5 have the same pivot and scale as shrine_broken and shrine_mended of the set Village and stand in for shrine_broken: one more stage for each layer whose
four repairs are done. 1 clears the beam from the door and lights the lamp inside, 2 fills the cracks of the walls, 3 the steps, 4 the left of the roof, 5 the right.
The crossed gold horns on the roof only come with the last repair. The scene `gifts` has what the village brings, each with the stage it first shows
at as `stage`, and 6 for the mended shrine. The scene `blessing` plays over the mended shrine when the story is done.
"""
import village_repairs as R
from village_repairs import House, V, finish
from parts import *
PARTS.clear(); PLACES.clear()
from variety import flower, ring, leaf
PARTS.clear(); PLACES.clear()
CRACKS = ((-90, -166, 80, 90), (84, -160, 100, 60), (-100, -40, 60, 24), (70, -40, 120, 24)); HOLES = ((-.42, .52, .15, .2), (.4, .35, .12, .16))
def stage(n):
    a = House(False, 47); a.add(V.shrine())
    k = House(False, 48); V.roof(k, 0, -300, -168, 60, 200, 'pine', 'pine2', cols=16)
    for i, hole in enumerate(HOLES): h = House(n >= 4 + i, 50 + i); patch(h, hole); k.add(h)
    a.add(k)
    for i, q in enumerate(CRACKS): a.m = n >= (2 if i < 2 else 3); a.crack(*q)
    a.m = False; b = finish(a.moss([(-120, -26, 60), (120, -26, 70), (20, -308, 70)][n // 2:] if n < 5 else []), -.7 + .14 * n)
    return b.fill('M-26,-140H26V-60H-26Z', 'glow_paper', .7).ell(0, -104, 15, 15, 'glow_core', .7).line('M-9,-140V-60M9,-140V-60M-26,-113H26M-26,-87H26', .5)
def patch(h, hole):
    """One hole in the roof, open with laths, or closed with gold."""
    keep = V.roof; R.roof = lambda *a, **k: None
    try: h.roofed(0, -300, -168, 60, 200, 16, [hole], 'pine', 'pine2')
    finally: R.roof = keep
for n in range(1, 6): part(f'shrine_stage_{n}', stage(n))
part('shrine_bell', Art().fill('M-5,-6H5V8H-5Z', 'wood2').ell(0, 24, 20, 19, 'brass').fill('M-20,26H20V31H-20Z', 'brass2', .6).fill('M-12,36Q0,31 12,36L10,40H-10Z', 'dark', 0).fill('M-13,14C-8,8 0,7 6,9C-2,12 -8,17 -11,23Z', 'brass1', 0), motion=[sway(3.4, 2.9)], gust=True)
a = Art(); [a.fill(f'M{-7+2*(i%2)},{i*15}C{-13},{i*15+6} {-9},{i*15+16} {-2},{i*15+17}C{8},{i*15+17} {13},{i*15+7} {7},{i*15}Z', ('red', 'white', 'coat')[i % 3], .7) for i in range(7)]; a.fill('M-6,104H6L11,136H-11Z', 'red', .8).line('M-3,108L-6,134M0,108V135M3,108L6,134', .5); part('shrine_bell_rope', a, motion=[bend(.05, 2.9, 1.2)], gust=True)
a = Art(); a.fill('M-54,6V-40H54V6Z', 'wood'); a.fill('M-60,-40H60V-50H-60Z', 'boot2'); [a.fill(f'M{x-3},-48H{x+3}V-40H{x-3}Z', 'dark', 0) for x in range(-48, 54, 12)]; a.fill('M-54,-6H54V0H-54Z', 'boot2', .5); [a.ell(x, -20, 11, 11, 'gold', .7).fill(f'M{x-3.5},-23.5h7v7h-7Z', 'wood', .5) for x in (-28, 0, 28)]; part('offering_box', a)
a = Art()
for r_, (y, n) in enumerate(((0, 3), (-47, 2), (-94, 1))):
    for i in range(n): x = (i - (n - 1) / 2) * 52; a.fill(f'M{x-24},{y+4}C{x-29},{y-14} {x-29},{y-28} {x-24},{y-43}H{x+24}C{x+29},{y-28} {x+29},{y-14} {x+24},{y+4}Z', 'cream'); a.fill(f'M{x-26},{y-6}C{x-10},{y-3} {x+10},{y-3} {x+26},{y-6}V{y-1}C{x+10},{y+2} {x-10},{y+2} {x-25},{y-1}ZM{x-26},{y-38}C{x-10},{y-35} {x+10},{y-35} {x+26},{y-38}V{y-33}C{x+10},{y-30} {x-10},{y-30} {x-27},{y-33}Z', 'straw', .5); (a.ell(x, y - 19, 9, 9, 'red', .5) if (i + r_) % 2 == 0 else a.fill(f'M{x},{y-29}l3,7h7l-6,4l3,8l-7,-5l-7,5l3,-8l-6,-4h7Z', 'gold', .5))
part('gift_barrels', a)
part('mirror_cakes', Art().fill('M-44,6V-6H-30V-22H30V-6H44V6Z', 'pine_w').ell(0, -36, 34, 16, 'white').ell(0, -60, 24, 13, 'white').ell(0, -80, 11, 10, 'orange').fill('M0,-88C4,-98 14,-98 20,-92C14,-86 6,-86 0,-88Z', 'leaf', .7).fill('M-34,-26L-44,-4L-30,-10L-26,-24ZM34,-26L44,-4L30,-10L26,-24Z', 'red', .6))
a = Art().fill('M-16,6L-20,-34H20L16,6Z', 'teal2'); a.line('M-19,-22H19', .6)
for x, y, L in ((-26, -96, 0), (0, -120, 0), (28, -92, 0)): a.fill(taper(curve((0, -30), (x * .3, -60), (x * .8, y * .8), (x, y), n=14), np.linspace(6, 3, 14)), 'bark', .8); [flower(a, x * k, -30 + (y + 30) * k - 3, 9, 'white' if i % 2 else 'pinkf', 5, 'gold') for i, k in enumerate((.6, .8, 1.02))]
part('plum_vase', a, motion=[sway(.7, 5.1)], gust=True)
part('gift_lantern', Art().fill('M-3,0V-150H3V0Z', 'wood').fill('M-24,-150H24L16,-160H-16Z', 'wood2').fill('M-17,-148H17L14,-100H-14Z', 'glow_paper').fill('M-10,-140H10L8,-108H-8Z', 'glow_core', 0).line('M-16,-132H16M-15,-116H15', .5).fill('M-17,-100H17V-94H-17Z', 'wood2').fill('M-22,6H22L14,-6H-14Z', 'stone'))
def garland():
    a = Art(); c = curve((-150, 0), (-70, 44), (70, 44), (150, 0), n=40); a.fill(taper(c, [6] * 40), 'straw')
    for i in range(2, 38, 3): x, y = c[i]; flower(a, x, y + 7, 9, ('pinkf', 'white', 'gold', 'red')[(i // 3) % 4], 5, 'gold' if (i // 3) % 4 != 2 else 'red')
    return a
part('flower_garland', garland(), motion=[bend(.03, 3.7, 1.2)], gust=True)
part('paper_wishes', Art().fill('M-70,6V-66H-62V6ZM62,6V-66H70V6Z', 'wood').line('M-66,-58H66M-66,-34H66', 1.6).fill(''.join(f'M{x},{y}l6,-5l6,5v18h-12Z' for y in (-56, -32) for x in range(-56, 54, 18)), 'cream', .7).fill('M-80,-64H80L70,-76H-70Z', 'red'), motion=[])
# ---- when all is mended: slow rays of gold, a halo of the wave, and sparks that rise
a = Art(); [a.fill(taper([(70 * math.cos(t), 70 * math.sin(t)), (330 * math.cos(t), 330 * math.sin(t))], [3, 24 if i % 2 else 11]), 'glow_gold1', 0) for i, t in enumerate(np.linspace(0, 6.283, 25)[:-1])]; part('blessing_rays', a, motion=[spin(3.2)])
a = Art(); a.fill(ring(0, 0, 196, 189), 'glow_gold', 0); a.fill(ring(0, 0, 176, 173.4), 'glow_gold1', 0)
for i in range(18): t = i / 18 * 6.283; a.add(Art().fill('M0,0C-4,-16 6,-26 18,-22C10,-18 8,-10 14,-4C8,-2 4,0 0,0Z', 'glow_gold', .3), 196 * math.cos(t), 196 * math.sin(t), 1, False, math.degrees(t) + 90)
part('blessing_halo', a, motion=[spin(-2.1), squash(6.1, x=(.98, 1.02), y=(.98, 1.02))])
for i, L in enumerate((92, 134)): c = curve((0, 0), (22 * (-1) ** i, -L * .3), (-22 * (-1) ** i, -L * .7), (8, -L), n=20); part(f'blessing_wisp_{i+1}', Art().fill(taper(c, 7 * np.sin(np.linspace(.1, 3.1, 20))), 'glow_gold', 0), motion=[bend(.16, 3.1 + i, 1.1, .8), bob(.05, .22, 3.9 + i)])
s_ = .95; X = 10
for n in range(1, 6): place(f'shrine_{n}', f'shrine_stage_{n}', X, 0, scale=s_, tag='shrine')
def gift(n, st, dx, y, **k): place('gifts', n, X + dx, y, **k); PLACES['gifts'][-1]['stage'] = st
gift('offering_box', 1, 0, .02, scale=.62); gift('shrine_bell', 1, 0, -1.13, scale=.56, tag='bell'); gift('shrine_bell_rope', 1, 0, -.975, scale=.40, parent='bell'); gift('plum_vase', 2, -.86, .02, scale=.62); gift('mirror_cakes', 3, .84, .02, scale=.56); gift('gift_barrels', 4, -1.52, .03, scale=.60); gift('flower_garland', 5, 0, -1.22, scale=.72); [gift('gift_lantern', 5, g * 1.18, .02, scale=.70, flip=g > 0) for g in (-1, 1)]; gift('paper_wishes', 6, 1.66, .02, scale=.56)
P = lambda *q, **k: place('blessing', *q, **k); P('blessing_rays', X, -1.5, scale=.9); P('blessing_halo', X, -1.5, scale=1.02); [P(f'blessing_wisp_{1 + i % 2}', X - 1.5 + .43 * i, -.5 - .5 * (i * 7 % 4) / 2, scale=.6 + .1 * (i % 3)) for i in range(8)]
if __name__ == '__main__': export(f'{sys.argv[1]}/Shrine')
