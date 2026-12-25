"""Things to break open, one kind for every layer. landings.py exports these with its own parts, in the set Landings.

LAYER is cedar, ice, rose, red, sea or seam:
  stash_LAYER           whole, standing on the floor and a little under a tile high. The lid moves now and then, as if something inside wanted out
  stash_LAYER_lid       the lid, a part of its own in the scene stash_LAYER; when it breaks, throw the lid up with the bits
  stash_LAYER_open      what is left on the floor afterwards; it can stay for good
  stash_LAYER_bit_1..3  pieces that fly, drawn around their middle so that they can turn
"""
from parts import *
from digging import shard
from landmarks import box
PARTS.clear(); PLACES.clear()
PAL.update(dict(st1='#d9a878', st2='#b06a4a', st3='#6e3f3a', sp1='#dfeee6', sp2='#9ccbd0', sp3='#4f88a4'))
def jar(w, neck, h, c, dark):
    """A round-bellied jar with its shaded side on the right."""
    out = f'M{-neck},{-h}C{-w*1.05:.0f},{-h*.86:.0f} {-w*1.1:.0f},{-h*.3:.0f} {-w*.6:.0f},4H{w*.6:.0f}C{w*1.1:.0f},{-h*.3:.0f} {w*1.05:.0f},{-h*.86:.0f} {neck},{-h}Z'
    return Art().fill(out, c).fill(f'M{neck*.4:.0f},{-h+2}C{w*.75:.0f},{-h*.8:.0f} {w*.66:.0f},{-h*.3:.0f} {w*.26:.0f},2H{w*.58:.0f}C{w*1.06:.0f},{-h*.3:.0f} {w:.0f},{-h*.84:.0f} {neck-1},{-h+2}Z', dark, 0).line(out, 1)
def crate(w, h, c, dark, trim):
    a = box(Art(), -w, -h, w, 4, c); box(a, -w, -h * .36, w, 4, dark, 0); a.line(f'M{-w},{-h*.66:.0f}H{w}M{-w},{-h*.32:.0f}H{w}', .7)
    for g in (-1, 1): box(a, min(g * w, g * (w - 13)), -h, max(g * w, g * (w - 13)), 4, trim, .8); [a.ell(g * (w - 6.5), y, 2, 2, 'dark', 0) for y in (-h + 9, -h * .5, -7)]
    return a
def broken(w, h, c, dark, seed, inside='crust2'):
    """The bottom of the thing with a torn edge, its dark inside, and crumbs beside it."""
    r = random.Random(seed); n = 9; x = np.linspace(-w, w, n); y = [-h * (.95 if i in (0, n - 1) else r.uniform(.3, .62) if i % 2 else r.uniform(.6, .95)) for i in range(n)]
    a = Art().fill(f'M{-w*.97:.0f},{-h*.86:.0f}Q0,{-h*1.25:.0f} {w*.97:.0f},{-h*.86:.0f}L{w*.72:.0f},0H{-w*.72:.0f}Z', inside, .7)
    a.fill('M' + 'L'.join(f'{p:.1f},{q:.1f}' for p, q in zip(x, y)) + f'L{w*.78:.0f},4H{-w*.78:.0f}Z', c); a.fill(f'M{w*.45:.0f},{-h*.3:.0f}L{w*.94:.0f},{-h*.72:.0f}L{w*.75:.0f},2H{w*.2:.0f}Z', dark, 0)
    for g, q in ((-1, 9), (1, 7), (1, 11)): X = g * (w + q * 1.7) + (q == 11) * 12; a.poly([(X - q, 4), (X - q * .4, 4 - q * 1.1), (X + q * .5, 4 - q * .7), (X + q, 4)], c if q != 7 else dark, .7)
    return a
def rope(a, y, w, c='dry'): return a.fill(f'M{-w},{y-5}Q0,{y+5} {w},{y-5}V{y+5}Q0,{y+15} {-w},{y+5}Z', c, .7).line('M' + 'M'.join(f'{x},{y+5-10*abs(x)/w*.6:.0f}l5,6' for x in range(int(-w) + 7, int(w) - 6, 11)), .5)
W, L, O = {}, {}, {}
# A cask of sake, wrapped in straw
a = Art().fill('M-40,4C-50,-24 -50,-60 -40,-84H40C50,-60 50,-24 40,4Z', 'cream').fill('M14,4C24,-24 24,-60 14,-84H40C50,-60 50,-24 40,4Z', 'dry1', 0).line('M-40,4C-50,-24 -50,-60 -40,-84H40C50,-60 50,-24 40,4Z', 1); rope(a, -76, 42); rope(a, -12, 44); a.ell(0, -42, 19, 18, 'red', .8).fill('M-10,-36C-4,-54 4,-54 10,-36C4,-42 -4,-42 -10,-36Z', 'cream', .4); W['cedar'] = a
L['cedar'] = (Art().fill('M-44,2V-8H44V2Z', 'wood').fill('M-5,-8V-16H5V-8Z', 'red', .7), -84); O['cedar'] = broken(42, 46, 'cream', 'dry1', 3); rope(O['cedar'], -10, 38)
# A tub of ice with something frozen in
a = Art().fill('M-46,4L-50,-70L-34,-84H36L50,-68L45,4Z', 'sp2').fill('M12,4L18,-70L36,-84L50,-68L45,4Z', 'sp3', 0).line('M-46,4L-50,-70L-34,-84H36L50,-68L45,4Z', 1).fill('M-46,-64L-32,-78H6L-2,-64Z', 'sp1', 0).line('M-34,-14L-20,-34M20,-54L34,-70M26,-12L36,-26', .7); a.ell(-8, -32, 14, 9, 'coral', .7).fill('M4,-32L18,-42V-22Z', 'coral', .7).ell(-14, -34, 2, 2, 'dark', 0); W['ice'] = a
L['ice'] = (Art().fill('M-54,2C-56,-14 -34,-22 -14,-20C2,-28 34,-24 44,-14C54,-12 56,-2 52,4C44,-2 38,12 30,2C20,-2 14,14 4,2C-8,-2 -14,10 -24,2C-34,-2 -44,10 -54,2Z', 'white'), -80); O['ice'] = broken(46, 42, 'sp2', 'sp3', 5, 'sp3')
# A tall jar from the desert
a = jar(44, 17, 92, 'st1', 'st2'); a.fill('M-45,-56Q0,-42 45,-56L46,-44Q0,-30 -46,-44Z', 'rose4', .7).line('M-44,-49l8,7l8,-3l8,7l8,-3l9,5l9,-5l8,3l8,-7l8,3l8,-7', .7).stroke('M-18,-88C-44,-92 -46,-72 -38,-62M18,-88C44,-92 46,-72 38,-62', 'st2', 6); W['rose'] = a
L['rose'] = (Art().fill('M-22,3V-7H22V3Z', 'st2').ell(0, -12, 7, 6, 'gold', .7), -92); O['rose'] = broken(38, 44, 'st1', 'st2', 8)
# A miner's crate with colour shining between the boards
a = crate(48, 76, 'dry2', 'wood', 'boot'); a.fill('M-30,-53L-18,-47H10L-2,-53Z', 'glow_blue' if 'glow_blue' in PAL else 'glass1', .3).fill('M0,-27H26L18,-22H6Z', 'pinkf', .3); W['red'] = a
L['red'] = (Art().fill('M-54,3V-9L52,-11V3Z', 'dry2').line('M-20,-9V3M18,-10V3', .7), -76); O['red'] = broken(46, 42, 'dry2', 'wood', 11); [O['red'].poly([(x - 9, -8), (x - 5, -24), (x + 6, -27), (x + 10, -10)], c, .7) for x, c in ((-16, 'glass1'), (6, 'pinkf'))]
# A sea chest that lay on the bottom for years
a = crate(50, 64, 'teal2', 'basalt2', 'copper2'); a.ell(0, -44, 9, 11, 'gold', .8).fill('M-2,-46h4l2,10h-8Z', 'dark', 0); [a.ell(x, y, q, q * .9, c, .6).ell(x, y, q * .4, q * .36, 'dark', 0) for x, y, q, c in ((-32, -8, 9, 'marb2'), (-20, -3, 7, 'coral'), (34, -30, 8, 'marb2'))]; W['sea'] = a
L['sea'] = (Art().fill('M-54,3C-54,-28 -34,-34 0,-34C34,-34 54,-28 54,3Z', 'teal2').line('M-50,-12H50', .7).fill('M-40,3C-40,-22 -36,-28 -28,-31L-18,-33C-26,-24 -27,-14 -27,3ZM40,3C40,-22 36,-28 28,-31L18,-33C26,-24 27,-14 27,3Z', 'copper2', .7).fill('M-14,-34C-22,-20 -6,-14 -12,2C4,-10 -4,-22 6,-34Z', 'weed', .6), -64); O['sea'] = broken(48, 38, 'teal2', 'basalt2', 14); [O['sea'].ell(x, -9 - y, 7, 7, 'white', .6) for x, y in ((-14, 0), (0, 3), (13, 0))]
# A blue and white vase, mended with gold once already
a = jar(43, 20, 88, 'white', 'marb2'); a.fill('M-20,-86H20V-76H-20Z', 'glaze', .5).fill('M-36,-16Q0,-4 36,-16L30,-4Q0,6 -30,-4Z', 'glaze', .5); [a.ell(9 * math.cos(t) - 8, 9 * math.sin(t) - 46, 7, 7, 'glaze', .5) for t in np.arange(5) * 1.2566]; a.ell(-8, -46, 5, 5, 'gold', .4).fill(taper([(40, -66), (22, -54), (26, -38), (8, -24), (14, -2)], [4, 6, 5, 6, 4]), 'glow_seam', .3); W['seam'] = a
L['seam'] = (Art().fill('M-24,3C-22,-10 22,-10 24,3Z', 'glaze').ell(0, -11, 6, 6, 'gold', .6), -88); O['seam'] = broken(36, 42, 'white', 'marb2', 17); O['seam'].fill(taper([(-22, -28), (-8, -16), (-12, 2)], [4, 5, 4]), 'glow_seam', .3)
BITS = dict(cedar=('cream', 'dry1', 'wood'), ice=('sp1', 'sp2', 'sp3'), rose=('st1', 'st2', 'st3'), red=('dry1', 'dry2', 'boot'), sea=('teal', 'teal2', 'basalt3'), seam=('white', 'marb2', 'glaze'))
for i, k in enumerate(W):
    part(f'stash_{k}', W[k]); lid, y = L[k]; part(f'stash_{k}_lid', lid, motion=[sway(1.6, 2.7 + i * .31), bob(0, .012, 1.9 + i * .23)]); part(f'stash_{k}_open', O[k])
    place(f'stash_{k}', f'stash_{k}', 0, 0); place(f'stash_{k}', f'stash_{k}_lid', 0, y / UNIT); r = random.Random(40 + i)
    for j in range(3):
        b = Art().poly([(-24 + 4 * j, -5), (22, -7), (17, 0), (25 - 3 * j, 6), (-20, 6), (-15, 1)], BITS[k][j], 1) if k in ('red', 'sea') and j < 2 else shard(r, (15, 20, 25)[j], BITS[k], .8, 4 + j % 2); part(f'stash_{k}_bit_{j+1}', b)
