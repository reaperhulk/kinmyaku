"""What only the story scenes need. Usage: story.py OUTDIR [PART ...]

  NAME_whole      buildings near the bathhouse as they stood before the earthquake, without a crack or any gold
  quake_gap       the crack that opens in the street, and quake_gap_light, the gold that shines up out of it
  spark           the bit of gold that Elara cannot leave alone
  night           a plain dark sheet, laid between the sky and the village by the scenes that play after dusk
  firework_N, sky_lantern      the night the village is whole again
  scroll_*        a hanging scroll in pieces, so that it can unroll to any length: rod, head, paper (stretched), foot, paw
  title_*         a seal for each layer, with the same letters as its pillar in the Seam
  bath_*, noren_* the inside of the bathhouse, with a foot bath for the last scene
"""
from parts import *
import village_repairs as R
from cedar_roots import path
from sea import claw
House, BUILD = R.House, R.BUILD
PARTS.clear(); PLACES.clear(); S = 'story'; T = UNIT
PAL.update(night='#101f42', nightsky='#1a2f5c', glow_fire1='#f6d27a', glow_fire2='#e8704c', glow_fire3='#9cd0dc', glow_fire4='#f4ecd0', paperw='#efe0b8', paperw2='#d8c494', silkb='#2f5478', silkb1='#4f7690', cypress='#d8b07c', cypress1='#ecd0a0', cypress2='#a87c50')
# Scrolls and seals can be read in the dark, so they are printed in inks that lamplight does not change.
PAL.update({'glow_' + k: PAL[k] for k in ('paperw', 'silkb', 'silkb1', 'red', 'wood', 'gold', 'dark')})

# ---- the village before the earthquake: the same drawings with every crack left out
mending = House.seam, House.patched, House.sewn
House.seam = House.patched = House.sewn = lambda self, *_: self
for r in ('shrine', 'stampOffice', 'teahouse', 'bathhouse', 'lift', 'workshop', 'forge', 'assayOffice', 'storehouse', 'festivalHall', 'carpenter', 'lanterns'):
    n, draw = BUILD[r]; part(f'{n}_whole', draw(True), weight=2.7)
House.seam, House.patched, House.sewn = mending

# ---- the crack
def jag(r, y0, y1, w0, w1, step=26, lean=0.):
    """Two ragged sides that meet at the bottom."""
    n = int((y1 - y0) / step); k = np.linspace(0, 1, n); mid = np.cumsum([0] + [r.uniform(-16, 16) + lean for _ in range(n - 1)]); w = w0 + (w1 - w0) * k ** .7
    y = y0 + (y1 - y0) * k; return np.array([mid - w * [r.uniform(.75, 1.2) for _ in k], y]).T, np.array([mid + w * [r.uniform(.75, 1.2) for _ in k], y]).T
def gap(r, grow, colour, key=1.):
    a = Art(); L, Q = jag(r, -5, 430, 74 * grow, 2); a.poly([*L, *Q[::-1]], colour, key)
    for i, g, long in ((4, 2.5, 150), (6, .55, 170), (9, 2.3, 120), (11, .8, 90)):
        p = [L[i] if g > 1.6 else Q[i]]
        for _ in range(int(long / 24)): g += r.uniform(-.4, .4); p.append(p[-1] + 24 * np.array([math.cos(g), abs(math.sin(g))]))
        a.fill(taper(p, np.linspace(19 * grow, 1, len(p))), colour, key * .6)
    return a
a = gap(random.Random(4), 1., 'crust2'); part('quake_gap', a, motion=())
light = gap(random.Random(4), .62, 'glow_seam', 0); light.add(gap(random.Random(4), .3, 'glow_seam1', 0)); part('quake_gap_light', light, fade=('y', 1., 1.))
def spark():
    a = Art()
    for i in range(8): g = i * math.pi / 4; q = 58 if i % 2 == 0 else 30; c, s_ = math.cos(g), math.sin(g); a.poly([(-s_ * 9, c * 9), (c * q, s_ * q), (s_ * 9, -c * 9)], 'glow_seam', .7)
    return a.ell(0, 0, 17, 17, 'glow_seam', 0).ell(0, 0, 10, 10, 'glow_seam1', 0)
part('spark', spark(), motion=[spin(40)])
part('night', Art().fill('M-70,-70H70V70H-70Z', 'nightsky', 0))

# ---- fireworks as they are cut in the prints: long thin petals, each with a bead of light at its tip
def firework(seed, rings, droop):
    r = random.Random(seed); a = Art()
    for q0, q1, n, c, w, bead in rings:
        for i in range(n):
            g = i * 2 * math.pi / n + r.uniform(-.03, .03); m = r.uniform(.92, 1.05); p0 = np.array([math.cos(g), math.sin(g)]); P = [p0 * (q0 + (q1 * m - q0) * k) + [0, droop * k * k * q1] for k in np.linspace(0, 1, 9)]
            a.fill(taper(P, [w * (.35 + .65 * k) for k in np.linspace(0, 1, 9)]), c, 0)
            if bead: a.ell(*P[-1], bead, bead, c, 0)
    return a
part('firework_1', firework(1, [(40, 218, 30, 'glow_fire1', 7, 7), (24, 130, 20, 'glow_fire2', 6, 5)], .10))
part('firework_2', firework(2, [(20, 196, 22, 'glow_fire3', 6, 8), (14, 104, 14, 'glow_fire4', 5, 4)], .16))
part('firework_3', firework(3, [(90, 176, 26, 'glow_fire2', 7, 8), (30, 78, 16, 'glow_fire1', 6, 5)], .06))
part('firework_4', firework(4, [(30, 236, 26, 'glow_fire1', 5, 0), (30, 170, 18, 'glow_fire4', 4, 3)], .42))
l = Art().fill('M-34,-52C-20,-66 20,-66 34,-52L25,26H-25Z', 'glow_paper').fill('M-20,-44C-10,-52 10,-52 20,-44L15,18H-15Z', 'glow_core', 0).fill('M-27,24H27V33H-27Z', 'wood', .8).line('M-12,-61L-9,24M12,-61L9,24', .6)
l.fill('M-7,22C-13,8 -3,2 0,-12C5,2 13,8 7,22Z', 'glow_hot', 0); part('sky_lantern', l, motion=[sway(4, 3.7), bob(.07, .05, 4.6, 6.1)])

# ---- the scroll. Its paper is one tile high and is stretched, so it has only upright lines.
W = 2.75 * T
def rod(w): return Art().fill(f'M{-w},-13H{w}V13H{-w}Z', 'glow_wood').line(f'M{-w+30},-4H{w-60}', .5).fill(f'M{-w-34},-19H{-w}V19H{-w-34}ZM{w},-19H{w+34}V19H{w}Z', 'glow_gold').line(f'M{-w-22},-19V19M{w+22},-19V19', .5)
part('scroll_rod', rod(W + 14))
part('scroll_head', Art().stroke(f'M{-W*.45},-6L0,-92L{W*.45},-6', 'glow_silkb', 7).ell(0, -94, 9, 9, 'glow_gold', .8).fill(f'M{-W},0H{W}V96H{-W}Z', 'glow_silkb').fill(f'M{-W*.52},0h22V96h-22ZM{W*.52},0h-22V96h22Z', 'glow_silkb1', .6).fill(f'M{-W},84H{W}V98H{-W}Z', 'glow_gold', .6))
part('scroll_foot', Art().fill(f'M{-W},0H{W}V82H{-W}Z', 'glow_silkb').fill(f'M{-W},0H{W}V13H{-W}Z', 'glow_gold', .6))
part('scroll_paper', Art().fill(f'M{-W},0H{W}V{T}H{-W}Z', 'glow_silkb', 0).fill(f'M{-W+44},0H{W-44}V{T}H{-W+44}Z', 'glow_gold', 0).fill(f'M{-W+52},0H{W-52}V{T}H{-W+52}Z', 'glow_paperw', 0).line(f'M{-W},0V{T}M{W},0V{T}M{-W+44},0V{T}M{W-44},0V{T}', 1.), cell=False)
paw = Art().fill('M-34,-34C-20,-40 22,-39 35,-33C40,-18 39,20 34,35C18,40 -20,39 -35,34C-40,16 -39,-18 -34,-34Z', 'glow_red', 0).fill('M0,2C12,2 20,12 19,20C18,28 8,26 0,26C-8,26 -18,28 -19,20C-20,12 -12,2 0,2Z', 'glow_paperw', 0)
[paw.ell(x, y, 7, 9, 'glow_paperw', 0) for x, y in ((-22, -4), (-9, -17), (9, -17), (22, -4))]; part('scroll_paw', paw)

# ---- a seal for each layer
def title(letters):
    a = House(True, 3); n = len(letters); h = 62 + 92 * (n - 1)
    a.fill(f'M-66,{-h-12}C-30,{-h-17} 34,{-h-9} 65,{-h-13}C70,{-h*.3} 62,{h*.4} 67,{h+12}C24,{h+8} -30,{h+17} -65,{h+11}C-70,{h*.3} -62,{-h*.4} -66,{-h-12}Z', 'glow_paperw', 1.1)
    a.fill(f'M-54,{-h}H54V{h}H-54ZM-46,{-h+8}V{h-8}H46V{-h+8}Z', 'glow_red', 0); a.letters(letters, 0, 0, 92 if n > 1 else 98, 'glow_dark', 'mincho', down=True); return a
for k, t in dict(cedar_roots='杉', fire_and_ice='火氷', rose_city='砂', red_earth='土', edge_of_the_sea='海', seam='金脈').items(): part(f'title_{k}', title(t))

# ---- inside the bathhouse
def planks():
    a = Art(); L = 3 * T; H = 8 * T; r = random.Random(2); n = 9; a.fill(f'M-6,{-H}H{L+6}V4H-6Z', 'cypress', 0)
    for i in range(n):
        x = i * L / n; w = L / n; a.fill(f'M{x},{-H}h{w}V4h{-w}Z', ('cypress', 'cypress1', 'cypress')[i * 5 % 3], 0).line(f'M{x},{-H}V4', .7)
        for _ in range(5): u = x + r.uniform(8, w - 8); v = -r.uniform(30, H - 60); q = r.uniform(30, 120); a.stroke(f'M{u:.0f},{v:.0f}q{r.uniform(-5,5):.0f},{q/2:.0f} 0,{q:.0f}', 'cypress2', 1.6)
    return a
part('bath_planks', planks(), period=3 * T)
part('bath_beam', Art().fill(f'M-8,-46H{3*T+8}V0H-8Z', 'wood').fill(f'M-8,0H{3*T+8}V9H-8Z', 'wood2', .5).fill(f'M{1.5*T-22},-60H{1.5*T+22}V26H{1.5*T-22}Z', 'wood2'), period=3 * T)
def mural():
    """Fuji over the sea in glazed tiles, as in the old public baths."""
    a = Art(); w, h = 3.7 * T, 3.5 * T; xs = np.linspace(-w, w, 90); clip = f'M{-w},{-h}H{w}V0H{-w}Z'
    a.fill(clip, 'frost', 0).fill(f'M{-w},{-h}H{w}V{-h*.72}C{w*.3},{-h*.66} {-w*.4},{-h*.80} {-w},{-h*.70}Z', 'sea3', 0); a.ell(w * .62, -h * .74, 40, 40, 'red', .8)
    a.fill(f'M{-w*.78},{-h*.30}C{-w*.40},{-h*.38} {-w*.24},{-h*.62} {-w*.10},{-h*.88}L{-w*.03},{-h*.855}L{w*.04},{-h*.88}C{w*.2},{-h*.62} {w*.42},{-h*.38} {w*.82},{-h*.30}Z', 'fuji', 1.)
    a.fill(f'M{-w*.255},{-h*.64}C{-w*.18},{-h*.74} {-w*.14},{-h*.80} {-w*.10},{-h*.88}L{-w*.03},{-h*.855}L{w*.04},{-h*.88}C{w*.09},{-h*.79} {w*.14},{-h*.72} {w*.2},{-h*.63}L{w*.12},{-h*.665}L{w*.07},{-h*.58}L{w*.0},{-h*.67}L{-w*.06},{-h*.57}L{-w*.13},{-h*.67}L{-w*.18},{-h*.60}Z', 'snow', .7)
    for j, (y, c, q) in enumerate(((.315, 'sea3', 60), (.24, 'sea2', 48), (.165, 'foam2', 54), (.10, 'sea1', 42))): a.poly([*zip(xs, -h * y + 9 * np.sin(xs / q + j * 1.7) + 4 * np.sin(xs / 21 + j)), (w, 0), (-w, 0)], c, .7)
    for x, s_ in ((-w * .70, 1.), (w * .74, .8)):
        a.fill(taper(curve((x, 0), (x + 14 * s_, -60 * s_), (x - 30 * s_, -120 * s_), (x + 16 * s_, -210 * s_)), np.linspace(22 * s_, 9 * s_, 24)), 'bark', .8)
        [a.ell(x + dx * s_, dy * s_, 62 * s_, 19 * s_, c, .8) for dx, dy, c in ((-46, -150, 'pine2'), (52, -186, 'pine'), (0, -232, 'pine2'))]
    a.fill(f'M{w*.18},{-h*.2}q36,16 86,0l-8,16h-66ZM{w*.18+40},{-h*.2}v-52c22,14 26,34 22,50Z', 'snow', .7)
    n = 26; a.line(''.join(f'M{-w + i * 2 * w / n:.1f},{-h}V0' for i in range(1, n)) + ''.join(f'M{-w},{-i * h / 12:.1f}H{w}' for i in range(1, 12)), .28)
    q = 13; a.fill(f'M{-w-q},{-h-q}H{w+q}V{-h}H{-w-q}ZM{-w-q},0H{w+q}V{q}H{-w-q}ZM{-w-q},{-h}H{-w}V0H{-w-q}ZM{w},{-h}H{w+q}V0H{w}Z', 'wood', .8); return a
part('bath_mural', mural())
part('bath_rim', Art().fill(f'M{-1.6*T},-2H0C10,-2 12,6 12,18C12,30 8,36 0,36H{-1.6*T}Z', 'cypress1').line(f'M{-1.6*T},10H-10M{-1.5*T},22H-60', .5).fill(f'M-18,36H2V{1.02*T}H-18Z', 'cypress2', .8))
part('bath_deck', Art().fill(f'M-6,-2H{2*T+6}V36H-6Z', 'cypress1').line(f'M0,10H{2*T}M30,22H{1.6*T}M{T},-2V10M{.3*T},10V22M{1.4*T},22V36', .5), period=2 * T)
part('bath_lantern', Art().stroke('M0,-150V0', 'dark', 3).fill('M-14,-4H14V5H-14ZM-14,92H14V101H-14Z', 'wood2', .8).fill('M-24,5C-46,24 -46,72 -24,92H24C46,72 46,24 24,5Z', 'glow_paper').ell(0, 50, 17, 26, 'glow_core', 0).line('M-37,28H37M-41,49H41M-37,70H37', .6), (0, -150), motion=[sway(2.2, 4.4)])
t = Art().fill('M-52,-44H4L-2,0H-46Z', 'cypress').fill('M-54,-34H6V-28H-54Z', 'brass2', .4).fill('M-51,-10H2V-5H-50Z', 'brass2', .4).line('M-36,-44L-32,0M-18,-44L-17,0', .5)
[t.fill(f'M16,{y}h64c8,0 8,15 0,15h-64Z', c, .8) for y, c in ((-16, 'trim'), (-31, 'seap1'), (-46, 'red'))]; part('bath_things', t)
part('bath_curtain_rod', Art().fill(f'M{-4*T},-8H{4*T}V6H{-4*T}Z', 'wood', .8))
plaque = Art().stroke('M-10,-62L0,-78L10,-62', 'red', 4).fill('M-62,-46L0,-68L62,-46V52H-62Z', 'pine_w1').line('M-54,-38L0,-57L54,-38', .5); part('plaque', plaque, (0, -78), motion=[sway(2.4, 3.3)], gust=True)
def noren(side):
    a = House(True, 1); x0, x1 = (-3.2 * T, -5) if side < 0 else (5, 3.2 * T); a.fill(f'M{x0},0H{x1}V{2.9*T}Q{(x0+x1)/2},{2.9*T+14} {x0},{2.9*T}Z', 'noren'); a.fill(f'M{x0},0H{x1}V22H{x0}Z', 'noren2' if 'noren2' in PAL else 'silkb', .6)
    m = (x0 + x1) / 2; a.line(f'M{m},{.6*T}V{2.9*T}', .9); a.ell(m, 1.35 * T, 118, 118, 'paperw', 0).letters('ゆ' if side < 0 else '湯', m, 1.35 * T, 176, 'noren', 'mincho'); return a
for s_, n in ((-1, 'noren_left'), (1, 'noren_right')): part(n, noren(s_), motion=[bend(.10, 3.1, 1.4, .3)])
petal = Art().fill('M0,-13C10,-9 9,6 3,13L0,9L-3,13C-9,6 -10,-9 0,-13Z', 'pinkf', .7); part('petal', petal, motion=[sway(50, 2.3)])
place(S, 'bath_planks', 0, 0, repeat=True)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
