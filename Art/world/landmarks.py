"""One large landmark for each travel place, for the caves where its stamp is hidden. Usage: landmarks.py PARTSDIR      writes PARTSDIR/Marks<Layer> and Assets/World/landmarks.json

Each landmark is 4 to 7 tiles wide and stands on one floor, with its middle at its pivot. The first placement of each one in the scene marks_LAYER has
the tag PLACE (such as `japan`), and all that moves on it rides on that tag, so a landmark is put into a cave by copying its family.
SIZE gives the open tiles each one needs, wide and high; it is written to Assets/World/landmarks.json, by layer, for the rooms that hold them.
"""
from parts import *
from cedar_roots import blob, path
from animals import through
from variety import limb, leaf, flower, ring
PARTS.clear(); PLACES.clear(); SETS, SIZE = {}, {}
def box(a, x0, y0, x1, y1, c, l=.8): return a.fill(f'M{x0:.1f},{y0:.1f}H{x1:.1f}V{y1:.1f}H{x0:.1f}Z', c, l)
def arch(a, x, y, w, h, c, l=.8, point=0):
    """An opening with a round head, or a pointed one; x is its middle and y its foot."""
    r = w / 2; return a.fill(f'M{x-r:.1f},{y:.1f}V{y-h+r:.1f}' + (f'Q{x-r:.1f},{y-h+r*.2:.1f} {x:.1f},{y-h-point:.1f}Q{x+r:.1f},{y-h+r*.2:.1f} {x+r:.1f},{y-h+r:.1f}' if point else f'A{r:.1f},{r:.1f} 0 0,1 {x+r:.1f},{y-h+r:.1f}') + f'V{y:.1f}Z', c, l)
def lit(a, x, y, w, h, bars=1, frame='wood2', c='glow_paper', head=True):
    (arch if head else lambda a, x, y, w, h, c, l: box(a, x - w / 2, y - h, x + w / 2, y, c, l))(a, x, y, w + 6, h + 4, frame, .7); (arch if head else lambda a, x, y, w, h, c, l: box(a, x - w / 2, y - h, x + w / 2, y, c, l))(a, x, y, w, h, c, 0)
    [a.line(f'M{x-w/2+w*(i+1)/(bars+1):.1f},{y:.1f}V{y-h*.86:.1f}', .7) for i in range(bars)]; return a.line(f'M{x-w/2:.1f},{y-h*.45:.1f}H{x+w/2:.1f}', .6)
def courses(a, seed, x0, y0, x1, y1, h, gap=.55):
    """Loose joints of cut stone, some left out so that the wall can breathe."""
    r = random.Random(seed); y = y1 - h; j = 0
    while y > y0 + 4:
        x = x0 + r.uniform(4, 20)
        while x < x1 - 14: w = r.uniform(26, 62); a.line(f'M{x:.0f},{y + r.uniform(-1, 1):.1f}h{min(w, x1 - x - 4):.0f}' + (f'v{h * .8:.0f}' if r.random() < gap else ''), .42); x += w + r.uniform(16, 60)
        y -= h; j += 1
    return a
def stick(a, d, c, w): return a.stroke(d, 'dark', w + 4).stroke(d, c, w)
def mound(w, h, c, seed=1, d=9): x = np.linspace(-1, 1, 50); return [*zip(x * w / 2, -h * np.maximum(np.cos(x * 1.5707), 0) ** .6 * (1 + .12 * np.sin(5 * x + seed))), (w / 2, d), (-w / 2, d)]
def family(layer, place_, w, h, x, rides, scale=1.):
    """Places the still part PLACE and what rides on it, as (part, dx, dy in drawing units, behind, options)."""
    S = 'marks_' + layer; SIZE.setdefault(layer, {})[place_] = [w, h]; u = scale / UNIT
    for behind in (True, False):
        for n, dx, dy, b, o in rides:
            if b == behind: o = dict(parent=place_) | o; place(S, n, x + dx * u, dy * u, scale=scale * o.pop('scale', 1), **o)
        if behind: place(S, place_, x, 0, tag=place_, scale=scale)
def done(layer, folder): SETS[folder] = dict(PARTS), dict(PLACES); PARTS.clear(); PLACES.clear()

# ==== 1 Cedar Roots: Japan, a path of a thousand red gates that climbs into the dark
def gates():
    a = Art(); box(a, -330, -8, 330, 8, 'stone2'); N = 9
    for i in range(N):                                               # the farthest first, each one nearer, larger and lower
        k = (i / (N - 1)) ** 1.25; s = .30 + .70 * k; y = -112 * (1 - k); x = 74 * math.sin((1 - k) * 2.6); w, h = 236 * s, 398 * s; c, d = ('red', 'red2') if i % 2 or i == N - 1 else ('red2', 'crust')
        if i == 0: arch(a, x, y, w * 1.5, h * .92, 'dark', 0); a.ell(x, y - h * .42, 26, 26, 'glow_core', 0)
        a.fill(f'M{x-w*.62:.1f},{y:.1f}L{x+w*.62:.1f},{y:.1f}L{x+w*.8:.1f},{y+17*s:.1f}H{x-w*.8:.1f}Z', 'stone' if i % 2 else 'stone2', .7)
        for g in (-1, 1):
            px = x + g * w / 2; q = 15 * s; a.fill(f'M{px-q+g*-3*s:.1f},{y-h*.93:.1f}H{px+q+g*-3*s:.1f}L{px+q*1.1:.1f},{y:.1f}H{px-q*1.1:.1f}Z', c, .9); a.fill(f'M{px+q*.3-g*3*s:.1f},{y-h*.93:.1f}H{px+q-g*3*s:.1f}L{px+q*1.1:.1f},{y:.1f}H{px+q*.3:.1f}Z', d, 0); box(a, px - q * 1.25, y - 34 * s, px + q * 1.25, y, 'wood2', .8)
        box(a, x - w * .58, y - h * .74, x + w * .58, y - h * .74 + 22 * s, c, .9); box(a, x - 13 * s, y - h * .92, x + 13 * s, y - h * .74, c, .7)
        a.fill(f'M{x-w*.72:.1f},{y-h*1.02:.1f}Q{x:.1f},{y-h*.93:.1f} {x+w*.72:.1f},{y-h*1.02:.1f}L{x+w*.68:.1f},{y-h*.90:.1f}Q{x:.1f},{y-h*.83:.1f} {x-w*.68:.1f},{y-h*.90:.1f}Z', c, .9); a.fill(f'M{x-w*.75:.1f},{y-h*1.07:.1f}Q{x:.1f},{y-h*.97:.1f} {x+w*.75:.1f},{y-h*1.07:.1f}L{x+w*.72:.1f},{y-h*1.01:.1f}Q{x:.1f},{y-h*.92:.1f} {x-w*.72:.1f},{y-h*1.01:.1f}Z', 'wood2', .9)
    r = random.Random(2); [a.ell(g * (180 + 38 * i) + r.uniform(-8, 8), -6 - 10 * (i % 2), 34 - 4 * i, 20 - 2 * i, ('leaf', 'leaf2')[i % 2], .8) for g in (-1, 1) for i in range(4)]; return a
part('japan', gates(), (0, 8)); part('gate_lantern', Art().line('M0,-10V2', 1.4).fill('M-10,2H10L12,8H-12Z', 'wood2').ell(0, 30, 21, 24, 'glow_paper').fill('M-14,14Q0,8 14,14Q8,20 -14,14Z', 'glow_core', 0).line('M-19,22Q0,27 19,22M-21,31Q0,36 21,31M-18,40Q0,45 18,40', .5).fill('M-11,51H11L8,58H-8Z', 'wood2'), (0, -10), motion=[sway(4, 3.3)], gust=True)
def stone_fox():
    """A messenger fox of a shrine: slender and upright, with a red bib, a rice jewel under its paw and its tail held high."""
    a = Art().fill('M-40,8L-36,-6H36L40,8Z', 'stone2').fill('M-34,-6V-16H34V-6Z', 'stone').fill('M14,-6V-16H34V-6Z', 'stone2', 0)
    a.fill('M-18,-18C-44,-20 -58,-42 -54,-68C-52,-84 -44,-98 -34,-108C-34,-96 -28,-88 -24,-76C-18,-58 -22,-44 -12,-32Z', 'ag1').fill('M-34,-108C-34,-96 -28,-88 -24,-76C-32,-84 -38,-84 -48,-84C-46,-94 -40,-102 -34,-108Z', 'red', .5).line('M-44,-74C-46,-54 -38,-38 -24,-28M-34,-72C-34,-56 -30,-46 -20,-36', .5)
    a.fill('M-26,-16C-30,-34 -22,-46 -14,-58C-10,-66 -10,-74 -6,-80H12C16,-68 20,-56 20,-42L22,-16Z', 'ag1').fill('M8,-80H12C16,-68 20,-56 20,-42L22,-16H12C14,-36 14,-58 8,-80Z', 'ag2', 0).fill('M-26,-16C-30,-34 -10,-42 -2,-28C2,-22 2,-18 0,-16Z', 'ag1', .8).line('M9,-16C10,-28 8,-38 6,-46M-10,-16v-4M-4,-16v-4M15,-16v-4', .6)
    a.ell(24, -21, 6, 6, 'gold', .7).fill('M24,-31C27,-29 27,-26 24,-25C21,-26 21,-29 24,-31Z', 'gold', .5)
    a.fill('M-10,-88L-16,-122C-8,-118 0,-110 3,-100ZM6,-100C6,-110 10,-118 17,-124C20,-112 19,-102 15,-94Z', 'ag1').fill('M-8,-96L-12,-114C-6,-110 -3,-105 -1,-100ZM9,-102C9,-108 12,-114 15,-117C16,-110 16,-104 13,-99Z', 'red', 0)
    a.fill('M-12,-80C-16,-94 -6,-106 6,-106C16,-105 20,-98 26,-92C32,-88 40,-86 44,-82C44,-77 36,-74 28,-74C20,-72 14,-68 6,-68C-2,-68 -10,-72 -12,-80Z', 'ag1').fill('M44,-82C44,-77 36,-74 28,-74C20,-72 14,-68 6,-68C-2,-68 -10,-72 -12,-80C2,-72 20,-80 44,-82Z', 'ag2', 0).ell(43, -83, 2.8, 2.2, 'dark', 0)
    a.fill('M-14,-74C-4,-64 10,-64 20,-72C24,-62 20,-50 6,-46C-8,-48 -18,-60 -14,-74Z', 'red', .9).fill('M-14,-74C-4,-64 10,-64 20,-72L21,-67C10,-59 -4,-59 -14.6,-69Z', 'red2', 0).ell(4, -58, 4, 4, 'gold', .6)
    return a.line('M12,-92C16,-89 21,-89 24,-91M43,-79C36,-79 32,-80 28,-82', .9).fill('M9,-96L15,-94L11,-92.4ZM14,-84L22,-83L15,-81Z', 'red', 0)
part('gate_fox', stone_fox())
family('cedar_roots', 'japan', 6, 4, 4, [('gate_fox', -232, 0, False, dict(scale=.94)), ('gate_fox', 232, 0, False, dict(scale=.94, flip=True)), *[('gate_lantern', g * 158, -372, False, dict(scale=.8)) for g in (-1, 1)]])
# ---- and a white castle on its fan of stone
def keep():
    a = Art(); a.fill('M-262,8C-236,-40 -222,-90 -214,-132H214C222,-90 236,-40 262,8Z', 'stone'); a.fill('M96,-132H214C222,-90 236,-40 262,8H150C122,-40 104,-90 96,-132Z', 'stone2', 0); courses(a, 5, -232, -132, 232, 6, 23, .8)
    def roof(y, w, h, over=30, ridge=False):
        u = w / 2 + over; a.fill(f'M{-u-10},{y-6}Q{-w*.40:.0f},{y-h*.3:.0f} {-w*.34:.0f},{y-h}H{w*.34:.0f}Q{w*.40:.0f},{y-h*.3:.0f} {u+10},{y-6}L{u-4},{y+9}Q0,{y+1} {-u+4},{y+9}Z', 'tile'); a.fill(f'M{-u+2},{y+1}Q0,{y-6} {u-2},{y+1}L{u-4},{y+9}Q0,{y+1} {-u+4},{y+9}Z', 'plaster', .5); n = int(w / 17); [a.line(f'M{x*.62:.0f},{y-h+3}Q{x*.8:.0f},{y-h*.4:.0f} {x:.0f},{y-5}', .5) for x in np.linspace(-u + 16, u - 16, n)]; box(a, -w * .35, y - h - 7, w * .35, y - h + 2, 'tile2')
    def gable(x, y, w, h): a.fill(f'M{x-w/2-9},{y+4}Q{x-w*.2:.0f},{y-h*.35:.0f} {x},{y-h}Q{x+w*.2:.0f},{y-h*.35:.0f} {x+w/2+9},{y+4}L{x+w/2-5},{y+4}Q{x+w*.14:.0f},{y-h*.2:.0f} {x},{y-h*.70:.0f}Q{x-w*.14:.0f},{y-h*.2:.0f} {x-w/2+5},{y+4}Z', 'tile').fill(f'M{x-w/2+6},{y+4}Q{x-w*.14:.0f},{y-h*.2:.0f} {x},{y-h*.70:.0f}Q{x+w*.14:.0f},{y-h*.2:.0f} {x+w/2-6},{y+4}Z', 'plaster', .6).ell(x, y - h * .24, 5, 6, 'gold', .6)
    y = -132
    for i, (w, h) in enumerate(((388, 78), (300, 66), (214, 58), (138, 52))):
        box(a, -w / 2, y - h, w / 2, y, 'plaster'); box(a, w * .22, y - h, w / 2, y, 'cream2', 0); box(a, -w / 2, y - 17, w / 2, y, 'namako', .6); n = (5, 4, 3, 2)[i]; [lit(a, x, y - 26, 20, 27, 2, head=False) for x in np.linspace(-w * .38, w * .38, n)]; y -= h; roof(y, w, 38, 30 - 3 * i); gable(0 if i % 2 == 0 else -w * .27, y - 2, w * .34 if i % 2 == 0 else w * .25, 46); gable(w * .27, y - 2, w * .25, 42) if i % 2 else None; y -= 36
    for g in (-1, 1): a.fill(f'M{g*42},{y-4}C{g*52},{y-14} {g*50},{y-28} {g*38},{y-40}C{g*42},{y-26} {g*34},{y-16} {g*28},{y-6}Z', 'gold', .7)
    return a
part('japan_castle', keep(), (0, 8)); part('castle_flag', Art().fill('M0,0H34V112H0Z', 'red').ell(17, 30, 11, 11, 'white', .5).line('M0,0V112', 1), motion=[bend(.10, 2.3, 1.3, .7)], gust=True); part('castle_flag_pole', Art().fill('M-3,6V-180H3V6Z', 'wood').fill('M0,-180H40V-174H0Z', 'wood', .8))
family('cedar_roots', 'japan_castle', 5, 4, 11, [(p, g * 246 + d, y, False, {}) for g in (-1, 1) for p, d, y in (('castle_flag_pole', 0, 8), ('castle_flag', 3, -166))], .92)
done('cedar_roots', 'MarksCedarRoots')

# ==== 2 Fire and Ice: Iceland, a church built like the basalt cliffs
def church():
    a = Art(); box(a, -300, -14, 300, 8, 'basalt3')
    for g in (-1, 1):                                               # the wings step down as the columns do
        for i in range(11): x = g * (50 + 23 * i); h = 330 * math.exp(-i * .27) + 46 + 5 * (i % 2); box(a, x - 11.5, -h, x + 11.5, -10, ('basalt1', 'ag2')[(i + (g > 0)) % 2] if g < 0 or i < 2 else ('basalt2', 'stone2')[i % 2], .8); a.fill(f'M{x-11.5},{-h}L{x},{-h-11}L{x+11.5},{-h}Z', 'snow', .8); a.line(f'M{x-3},{-h+12}V-14', .35)
    box(a, -46, -470, 46, -10, 'ag2'); box(a, 14, -470, 46, -10, 'stone', 0); [box(a, x - 5, -470, x + 5, -150, 'ag1' if x < 14 else 'ag2', .6) for x in (-34, -12, 12, 34)]
    a.fill('M-46,-470L-32,-512H32L46,-470Z', 'ag2').fill('M-32,-512L0,-592L32,-512Z', 'stone').fill('M4,-583L32,-512H12Z', 'stone2', 0).fill('M-32,-512L0,-592L10,-566C-2,-556 -4,-540 -16,-534C-18,-524 -26,-518 -32,-512Z', 'snow', .6); a.fill('M-3,-590H3V-634H-3ZM-13,-622H13V-616H-13Z', 'gold', .7)
    [lit(a, x, -396, 15, 50, 0) for x in (-23, 0, 23)]; a.ell(0, -352, 21, 21, 'ag1').ell(0, -352, 16, 16, 'glow_core', .5).line('M0,-352V-364M0,-352L8,-347', 1.2)
    arch(a, 0, -10, 78, 132, 'basalt3', .9, 14); arch(a, 0, -10, 58, 112, 'glow_paper', .7, 12); a.line('M0,-10V-130M-29,-52H29M-29,-88H29', .8); [lit(a, g * (96 + 46 * i), -30, 17, 56 - 12 * i, 0, 'basalt3') for g in (-1, 1) for i in range(3)]
    a.poly([*mound(620, 24, 0, 4)], 'snow'); a.fill('M60,-18C150,-26 250,-16 310,9H40Z', 'ice2', 0); return a
part('iceland', church(), (0, 8))
def horse():
    """A small, sturdy Icelandic horse in its winter coat. Its head is a part of its own."""
    a = Art().fill('M-54,-76C-66,-74 -74,-52 -72,-30C-71,-18 -68,-10 -60,-5C-61,-12 -58,-17 -55,-21C-54,-15 -52,-12 -49,-10C-49,-26 -45,-46 -45,-62Z', 'dry1').line('M-58,-66C-66,-50 -66,-34 -63,-18M-53,-62C-58,-48 -58,-36 -56,-26', .45)
    a.fill('M28,-40C31,-24 30,-14 31,0H42C41,-14 46,-26 48,-40Z', 'cu3', .8).fill('M-36,-40C-32,-26 -30,-20 -30,-10L-29,0H-18C-19,-14 -18,-24 -14,-36Z', 'cu3', .8)
    a.fill('M-54,-66C-61,-54 -58,-42 -52,-34C-47,-26 -50,-16 -47,-8L-47,0H-34L-36,-9C-35,-19 -31,-26 -24,-30C-8,-24 8,-24 20,-28C21,-18 20,-10 19,0H32C31,-12 34,-22 40,-30C51,-37 57,-50 55,-64C53,-80 40,-84 28,-80C10,-75 -10,-79 -28,-82C-43,-83 -50,-76 -54,-66Z', 'cu2')
    a.fill('M-52,-34C-47,-26 -50,-16 -47,-8L-36,-9C-35,-19 -31,-26 -24,-30C-8,-24 8,-24 20,-28L20,-10L31,-10C31,-18 34,-24 40,-30C50,-36 55,-46 55,-56C46,-42 34,-37 18,-38C0,-39 -14,-38 -26,-42C-38,-45 -48,-42 -57,-46C-56,-41 -54,-37 -52,-34Z', 'cu3', 0)
    a.fill('M-46.6,-15L-47,0H-34L-35.6,-12ZM19.6,-14L19,0H32L31.4,-15Z', 'ag1', .5).fill('M-47,-4.5V0.5H-33.6L-34.6,-5ZM19.2,-5L18.6,0.5H32.4L32,-4.5Z', 'dark', 0)
    return a.fill('M-34,-77C-16,-73 4,-71 24,-75C10,-70 -16,-68 -34,-77Z', 'cu1', 0).line('M-42,-62l-4,7M-34,-68l-3,7M-20,-34l-4,-6M-6,-32l-4,-6M8,-33l-4,-6M-4,-60l-4,6M12,-58l-4,6M30,-52l-4,6M-26,-54l-4,6M44,-44l-3,-6', .45)
part('horse', horse()); part('horse_head', Art().fill('M10,-54L10,-68L20,-58Z', 'cu3', .7).fill('M-18,12C-18,-12 -4,-38 12,-54L18,-67L25,-54C34,-49 42,-39 51,-26C57,-20 56,-10 48,-9C42,-8 36,-12 31,-17C26,-19 22,-17 20,-10C17,0 19,10 20,18C10,26 -8,24 -18,12Z', 'cu2').fill('M20,-10C17,0 19,10 20,18C12,24 2,24 -4,22C6,12 8,-6 16,-18C20,-22 26,-20 31,-17C26,-19 22,-17 20,-10Z', 'cu3', 0).fill('M44,-34L51,-26C57,-20 56,-10 48,-9C42,-8 38,-11 34,-14C36,-22 40,-28 44,-34Z', 'cu1', 0)
    .ell(50, -18, 1.8, 2.4, 'dark', 0).line('M43,-12C46,-13 48,-13 50,-12M30,-18C24,-22 22,-30 27,-37', .55).ell(33.5, -39, 2.8, 3.4, 'dark', 0).ell(34.4, -40.4, .9, 1, 'white', 0)
    .fill('M16,-63C0,-58 -24,-32 -25,10C-20,6 -17,2 -15,-4C-14,4 -11,9 -7,12C-4,4 -4,-4 -3,-10C1,-7 4,-4 8,-2C6,-14 9,-26 16,-36C22,-33 29,-37 32,-46C27,-56 22,-61 16,-63Z', 'dry1', .8).line('M10,-54C-4,-42 -14,-22 -15,-4M14,-50C4,-38 -2,-24 -3,-10M18,-56C24,-52 27,-48 27,-42', .5), (0, 4), motion=[sway(5, 4.9)], gust=True)
family('fire_and_ice', 'iceland', 5, 5, 4, [('horse', -224, 0, False, dict(scale=.8)), ('horse_head', -224 + 38, -56, False, dict(scale=.8)), ('horse', 232, 0, False, dict(scale=.72, flip=True)), ('horse_head', 232 - 34, -50, False, dict(scale=.72, flip=True))])
# ==== Antarctica: a ship of the old explorers held fast in the ice
def ship():
    a = Art()
    for x, h, y in ((-150, 470, 0), (0, 540, 1), (142, 440, 2)):
        a.fill(taper([(x, -90), (x + 4, -90 - h)], [15, 5]), 'wood'); [a.fill(taper([(x - w, -90 - h * k + 5), (x + 2, -90 - h * k - 2), (x + w, -90 - h * k + 5)], [4, 9, 4]), 'wood') for k, w in ((.42, 98), (.66, 78), (.86, 54))]; a.fill(f'M{x-22},{-90-h*.7:.0f}h48l-5,20h-38Z', 'wood2', .8)
    [a.line(q, .8) for q in ('M-150,-556L0,-626L142,-526L286,-160M-150,-556L-262,-150M0,-626L-262,-150M142,-526L0,-300M-150,-400L0,-540M0,-400L142,-470M-150,-560L-60,-128M0,-630L-90,-128M0,-630L90,-128M142,-530L60,-128M142,-530L226,-136M-150,-560L-236,-136',)]
    a.fill(taper([(230, -138), (300, -176), (356, -196)], [16, 11, 5]), 'wood'); hull = 'M-284,-168C-250,-150 -200,-138 -120,-134H120C190,-138 236,-148 268,-160C262,-110 236,-60 206,8H-196C-240,-40 -272,-100 -284,-168Z'; a.fill(hull, 'boot2'); a.fill('M-284,-168C-250,-150 -200,-138 -120,-134H120C190,-138 236,-148 268,-160L262,-128C200,-112 80,-108 -60,-108C-160,-108 -240,-122 -276,-138Z', 'coat', .8); a.fill('M-276,-138C-240,-122 -160,-108 -60,-108C80,-108 200,-112 262,-128L261,-118C200,-102 80,-98 -60,-98C-160,-98 -240,-112 -274,-128Z', 'gold', .6)
    [a.line(f'M{-262+12*i},{-88+24*i}C-120,{-62+24*i} 100,{-62+24*i} {246-14*i},{-82+24*i}', .5) for i in range(3)]; [a.ell(x, -92, 10, 10, 'brass').ell(x, -92, 6.6, 6.6, 'glow_paper', .5) for x in (-190, -130, -70, -10, 50, 110, 170)]
    box(a, -214, -172, -120, -134, 'wood'); [lit(a, x, -140, 17, 20, 1, 'boot2', head=False) for x in (-194, -168, -142)]; a.fill('M-222,-172H-112L-120,-182H-214Z', 'boot2')
    for x, y, w in ((-150, -286, 98), (-150, -400, 76), (0, -316, 96), (0, -446, 78), (142, -274, 92), (142, -380, 74)): a.fill(f'M{x-w+6},{y-1}C{x-w*.5:.0f},{y+16} {x-w*.3:.0f},{y+13} {x},{y+17}C{x+w*.3:.0f},{y+13} {x+w*.5:.0f},{y+16} {x+w-6},{y-1}Z', 'cream', .8).line(f'M{x-w*.5:.0f},{y}v13M{x+w*.5:.0f},{y}v13M{x},{y}v15', .6)
    for x, h, w, c in ((-280, 74, 120, 'ice2'), (-180, 46, 130, 'ice1'), (-70, 34, 150, 'ice2'), (60, 42, 140, 'ice1'), (176, 58, 130, 'ice2'), (274, 84, 110, 'ice1')): a.poly([(x - w / 2, 10), (x - w * .36, -h * .6), (x - w * .1, -h), (x + w * .16, -h * .74), (x + w * .34, -h * .5), (x + w / 2, 10)], c); a.poly([(x + w * .16, -h * .74), (x + w * .34, -h * .5), (x + w / 2, 10), (x + w * .1, 10)], 'ice3', .5)
    return a.poly(mound(700, 18, 0, 3), 'snow')
part('antarctica', ship(), (0, 8)); part('ship_pennant', Art().fill('M0,-9C30,-14 60,-4 96,0C60,5 30,12 0,9Z', 'red'), motion=[bend(.16, 1.9, 1.3, 1, 'x')], gust=True)
def gull(): return Art().fill('M-52,-14C-36,-30 -14,-22 0,-4C14,-22 36,-30 52,-14C34,-16 18,-6 6,8C2,12 -2,12 -6,8C-18,-6 -34,-16 -52,-14Z', 'white').fill('M-52,-14C-46,-20 -40,-22 -34,-22L-30,-16C-38,-17 -46,-16 -52,-14ZM52,-14C46,-20 40,-22 34,-22L30,-16C38,-17 46,-16 52,-14Z', 'dark', 0)
part('ice_gull', gull(), motion=[bob(.9, .28, 6.1, 13.0), squash(1.7, y=(.7, 1.1))])
family('fire_and_ice', 'antarctica', 6, 5, 11, [('ship_pennant', 5, -634, False, {}), ('ship_pennant', -145, -556, False, dict(scale=.7)), ('ice_gull', -40, -520, True, dict(scale=.6)), ('ice_gull', 210, -420, True, dict(scale=.5))])
done('fire_and_ice', 'MarksFireAndIce')

# ==== 3 Rose City: Jordan, the narrow way between the cliffs, lit by candles, with the temple at its end
def siq():
    a = Art(); a.fill('M-150,0V-588C-90,-592 -40,-600 6,-596C50,-592 96,-594 150,-588V0Z', 'rose1', .9); f_ = Art()     # the temple in the sun, under a far cliff that fills the gap to its top
    a.fill(taper([(x, -486 - 12 * math.sin(x / 38)) for x in np.linspace(-130, 130, 40)], np.sin(np.linspace(.1, 3.04, 40)) * 15), 'sand1', .5).fill(taper([(x, -428 - 10 * math.sin(x / 34 + 1)) for x in np.linspace(-130, 130, 40)], np.sin(np.linspace(.1, 3.04, 40)) * 9), 'rose2', .5)
    box(f_, -112, -178, 112, 0, 'rose2'); [box(f_, x - 9, -160, x + 9, -16, 'rose1', .8) for x in (-92, -52, 52, 92)]; [box(f_, x - 13, -170, x + 13, -158, 'sand1', .6) for x in (-92, -52, 52, 92)]; box(f_, -120, -190, 120, -174, 'rose1'); f_.fill('M-66,-190L0,-232L66,-190Z', 'rose1').fill('M-44,-194L0,-222L44,-194Z', 'rose3', .5); arch(f_, 0, -10, 52, 128, 'rose4'); box(f_, -122, -14, 122, 0, 'rose1'); box(f_, -108, -300, -62, -232, 'rose2'); box(f_, 62, -300, 108, -232, 'rose2'); [box(f_, x - 5, -292, x + 5, -234, 'rose1', .6) for x in (-98, -72, 72, 98)]; f_.fill('M-114,-300L-62,-330V-300ZM114,-300L62,-330V-300Z', 'rose1')
    box(f_, -32, -296, 32, -232, 'rose3'); [box(f_, x - 5, -292, x + 5, -234, 'rose1', .6) for x in (-26, 0, 26)]; f_.fill('M-40,-296Q0,-352 40,-296Z', 'rose1').fill('M-9,-326C-14,-342 -8,-352 0,-360C8,-352 14,-342 9,-326Z', 'sand1'); a.add(f_, 0, -6, 1)
    r = random.Random(3)
    for g in (-1, 1):                                               # two banded cliffs that lean together
        edge = [(g * (40 + 46 * abs(math.sin(y / 97 + g)) + 22 * math.sin(y / 41)), -y) for y in range(-10, 600, 14)]; out = [(g * (308 - 34 * math.sin(max(y, 0) / 600 * 1.6) - 14 * math.sin(y / 60) - 70 * max(0, (y - 430) / 160) ** 2), -y) for y in range(590, -11, -30)]; a.poly(edge + out, 'rose2', 1)
        for j, c in enumerate(('rose3', 'rose1', 'rose4', 'rose1', 'rose3', 'sand1', 'rose3', 'rose1')):
            y = 40 + 68 * j; L = [(x, -y - 24 * math.sin(x / 70 + j) - 9 * math.sin(x / 27 + j * 2) - .16 * x) for x in np.linspace(g * 300, g * 40, 40)]; e = lambda yy: np.interp(-yy, [-q[1] for q in edge], [abs(q[0]) for q in edge]); o = lambda yy: np.interp(-yy, [-q[1] for q in out[::-1]], [abs(q[0]) for q in out[::-1]]); L = [q for q in L if e(q[1]) + 6 < abs(q[0]) < o(q[1]) - 6]
            if len(L) > 4: a.fill(taper(L, np.sin(np.linspace(.1, 3.04, len(L))) * (11 + 5 * (j % 3))), c, .5)
        a.poly(edge + [(x + g * (18 + 8 * math.sin(y / 30)), y) for x, y in edge[::-1]], 'rose4', 0); a.line(path(np.array(edge)), 1.2)
    a.fill('M-318,8C-200,-14 -90,-8 0,-6C90,-8 200,-14 318,8Z', 'sand1'); return a.fill('M40,-5C120,-10 220,-10 318,8H20Z', 'sand2', 0)
part('jordan', siq(), (0, 8)); part('siq_candle', Art().fill('M-13,4L-16,-26H16L13,4Z', 'glow_paper').fill('M-9,2L-11,-16H11L9,2Z', 'glow_core', 0).fill('M-16,-26H16L14,-31H-14Z', 'cream', .7)); part('siq_flame', Art().fill('M0,0C-8,-6 -5,-15 0,-24C5,-15 8,-6 0,0Z', 'glow_hot', .5), motion=[squash(.83, x=(.85, 1.1), y=(.85, 1.12)), sway(5, 1.3)], gust=True)
C_ = [(-214, 0), (-158, 2), (-104, 3), (-62, 0), (62, 0), (104, 3), (158, 2), (214, 0)]
family('rose_city', 'jordan', 5, 5, 4, [(p, x, y + d, False, {}) for x, y in C_ for p, d in (('siq_flame', -20), ('siq_candle', 0))])
# ==== Egypt: four seated kings cut from the cliff
def colossi():
    a = Art(); a.fill('M-356,8L-322,-396C-200,-436 200,-436 322,-396L356,8Z', 'sand2'); a.fill('M140,-420C210,-416 280,-408 322,-396L356,8H200Z', 'sand3', 0); a.fill('M-306,-372H306L312,-342H-312Z', 'sand1'); [a.fill(f'M{x-6},-346V-360a6,8 0 0,1 12,0V-346Z', ('coat', 'red', 'gold')[i % 3], .4) for i, x in enumerate(range(-290, 300, 20))]
    r = random.Random(5); [a.line(f'M{x:.0f},{y:.0f}q{r.uniform(8,20):.0f},-4 {r.uniform(20,44):.0f},2', .4) for x, y in ((r.uniform(-310, 270), r.uniform(-330, -20)) for _ in range(22))]
    def king(x):
        k = Art(); box(k, -56, -26, 56, 0, 'sand1'); box(k, -52, -178, 52, -26, 'sand3'); k.fill('M-44,-26L-40,-122H40L44,-26Z', 'sand1'); k.fill('M-40,-122C-46,-140 -44,-150 -34,-152H34C44,-150 46,-140 40,-122Z', 'sand1'); k.line('M0,-26V-120M-22,-30V-60M22,-30V-60', 1); k.fill('M-46,-26H-6V-12H-46ZM6,-26H46V-12H6Z', 'sand1', .8)
        k.fill('M-44,-150C-48,-196 -50,-214 -40,-222H40C50,-214 48,-196 44,-150Z', 'sand1').fill('M-44,-222C-50,-190 -50,-160 -44,-146L-30,-146V-204ZM44,-222C50,-190 50,-160 44,-146L30,-146V-204Z', 'sand2', .7); k.fill('M-40,-150H40V-140H-40Z', 'sand2', .7)
        k.fill('M-36,-222C-50,-226 -46,-280 -26,-292H26C46,-280 50,-226 36,-222L26,-208H-26Z', 'coat').line('M-40,-240L-24,-236M-42,-252L-26,-250M-40,-264L-26,-264M40,-240L24,-236M42,-252L26,-250M40,-264L26,-264', .9); k.fill('M-24,-224V-266C-20,-280 20,-280 24,-266V-224C16,-206 -16,-206 -24,-224Z', 'sand1'); k.fill('M-7,-210H7L5,-186H-5Z', 'gold', .8); k.fill('M-26,-268C-20,-284 20,-284 26,-268L26,-276C20,-292 -20,-292 -26,-276Z', 'gold', .7).ell(0, -286, 5, 9, 'red', .6)
        k.fill('M-24,-292C-28,-316 -18,-330 0,-332C18,-330 28,-316 24,-292Z', 'sand1').ell(0, -334, 8, 9, 'sand1'); k.line('M-15,-248q6,-5 11,0M4,-248q6,-5 11,0M-7,-226q7,4 14,0M0,-246V-236', 1.1); a.add(k, x, -4)
    [king(x) for x in (-248, -122, 122, 248)]; box(a, -46, -218, 46, 0, 'sand1'); box(a, -32, -186, 32, 0, 'dark'); box(a, -26, -178, 26, 0, 'glow_paper', 0); a.fill('M-26,0L-10,-60V-150H10V-60L26,0Z', 'glow_core', 0); box(a, -54, -230, 54, -214, 'sand2'); a.fill('M0,-290C-20,-290 -20,-262 -10,-256L-14,-236H14L10,-256C20,-262 20,-290 0,-290Z', 'brass').ell(0, -298, 13, 13, 'red', .8)
    for g in (-1, 1): a.fill(f'M{g*60},0V-52q{g*9},-16 {g*18},0V0Z', 'sand1', .8)
    return a.poly(mound(760, 14, 0, 2), 'sand1').fill('M-356,9C-330,-34 -270,-30 -214,9Z', 'sand1')
part('egypt', colossi(), (0, 8)); part('sun_ray', Art().fill('M-16,0L-74,250H96L16,0Z', 'glow_core', 0), fade=('y', 0, .42), motion=[sway(1.6, 9.3)])
family('rose_city', 'egypt', 6, 4, 11, [('sun_ray', 0, -196, False, dict(scale=.74))])
# ==== Morocco: a town of earth towers on its hill behind a gate of blue tile
def kasbah():
    a = Art(); a.fill('M-340,8C-318,-60 -260,-96 -210,-112C-120,-150 100,-160 214,-112C270,-92 322,-50 340,8Z', 'sand3'); r = random.Random(8)
    def tower(x, y, w, h, c, d, crown=True):
        q = w * .07; a.fill(f'M{x-w/2:.0f},{y}L{x-w/2+q:.0f},{y-h}H{x+w/2-q:.0f}L{x+w/2:.0f},{y}Z', c); a.fill(f'M{x+w*.16:.0f},{y}L{x+w*.15:.0f},{y-h}H{x+w/2-q:.0f}L{x+w/2:.0f},{y}Z', d, 0); n = max(3, int(w / 15)); 
        if crown: [a.fill(f'M{u-5:.1f},{y-h+1}v-8h3v-7h4v7h3v8Z', c, .7) for u in np.linspace(x - w / 2 + q + 5, x + w / 2 - q - 5, n)]
        for j in range(int(h / 74)):
            v = y - h + 30 + 62 * j; [a.fill(f'M{u-6:.1f},{v}l6,-9l6,9l-6,9Z', d, .5) for u in np.linspace(x - w * .28, x + w * .28, 3)] if j == 0 else None; [lit(a, u, v + 34, 10, 19, 0, 'boot2') if r.random() < .72 else arch(a, u, v + 34, 10, 19, 'boot2', .5) for u in ((x - w * .22, x + w * .2) if w > 48 else (x,))]
    for q in ((-196, -84, 72, 150, 'clay1', 'clay'), (190, -84, 74, 168, 'clay1', 'clay'), (-120, -110, 64, 214, 'clay', 'red_e1'), (112, -112, 66, 238, 'clay', 'red_e1'), (-46, -118, 62, 268, 'clay1', 'clay'), (34, -118, 58, 310, 'clay', 'cu2'), (-248, -44, 74, 118, 'clay', 'cu2'), (250, -44, 76, 104, 'clay1', 'clay'), (-158, -36, 88, 128, 'clay1', 'clay'), (160, -36, 90, 138, 'clay', 'cu2')): tower(*q)
    box(a, -112, -186, 112, 0, 'clay1'); box(a, 62, -186, 112, 0, 'clay', 0); [a.fill(f'M{u-8:.1f},-185v-9h5v-9h6v9h5v9Z', 'clay1', .8) for u in np.linspace(-100, 100, 11)]; box(a, -86, -170, 86, 0, 'white'); box(a, -80, -164, 80, 0, 'teal2', .5)
    for i in range(10):
        for j in range(10):
            u, v = -72 + 16 * i, -156 + 16 * j; a.fill(f'M{u},{v-6.4}L{u+2},{v-2}L{u+6.4},{v}L{u+2},{v+2}L{u},{v+6.4}L{u-2},{v+2}L{u-6.4},{v}L{u-2},{v-2}Z', ('glass1', 'white', 'gold')[(i + 2 * j) % 3], 0)
    hs = 'M-40,0V-52C-58,-66 -56,-118 0,-126C56,-118 58,-66 40,-52V0Z'; b = Art().fill(hs, 'white').fill('M-32,0V-54C-48,-68 -46,-108 0,-116C46,-108 48,-68 32,-54V0Z', 'dark'); a.add(b, 0, 0, 1.0); a.fill('M-30,0V-48C-40,-62 -38,-98 0,-106C38,-98 40,-62 30,-48V0Z', 'glow_paper', 0).fill('M-30,0V-34H30V0Z', 'glow_core', 0); a.line('M0,-104V0', .6)
    a.fill('M-350,9C-300,-10 -200,-4 -120,-2H120C200,-4 300,-10 350,9Z', 'sand1'); return a
part('morocco', kasbah(), (0, 8)); part('kasbah_flag', Art().fill('M0,-30C22,-36 40,-22 62,-28V4C40,10 22,-4 0,2Z', 'red').fill('M28,-24l3,8h8l-7,5l3,8l-7,-5l-7,5l3,-8l-7,-5h8Z', 'leaf', .4).line('M0,-34V46', 2.4), motion=[bend(.10, 2.1, 1.3, .8, 'x')], gust=True)
part('gate_lamp', Art().line('M0,0V26', 1.2).fill('M-9,26H9L14,38H-14Z', 'brass').fill('M-14,38H14L10,64H-10Z', 'glow_glass').line('M-5,38L-3,64M5,38L3,64', .7).fill('M-10,64H10L0,76Z', 'brass'), motion=[sway(4, 3.1)], gust=True)
part('stork', Art().stroke('M-3,-2V-26M4,-2V-26', 'red', 2.6).fill('M-20,-28C-18,-44 0,-48 12,-42C22,-38 20,-26 6,-24C-6,-22 -16,-22 -20,-28Z', 'white').fill('M-26,-26C-22,-38 -10,-40 -2,-36C-6,-26 -16,-22 -26,-26Z', 'dark', .5).fill(taper(curve((8, -40), (18, -50), (8, -58), (14, -68)), np.linspace(9, 6, 24)), 'white').ell(15, -70, 6, 5.4, 'white').fill('M19,-72L44,-64L19,-66Z', 'red', .6).ell(16, -71, 1.4, 1.6, 'dark', 0).fill('M-26,2C-20,-8 20,-8 26,2C14,8 -14,8 -26,2Z', 'shade').line('M-20,0l12,-5M-4,2l14,-7M8,3l10,-6', .6), motion=[bob(0, .01, 2.9)])
family('rose_city', 'morocco', 5, 4, 18, [('kasbah_flag', 34, -470, True, dict(scale=.9)), ('stork', -46, -398, False, dict(scale=.8)), ('gate_lamp', -98, -150, False, dict(scale=.8)), ('gate_lamp', 98, -150, False, dict(scale=.8))])
done('rose_city', 'MarksRoseCity')
if __name__ == '__main__':
    import landmarks_deep
    for folder, (parts, places) in {**SETS, **landmarks_deep.SETS}.items():
        PARTS.clear(); PARTS.update(parts); PLACES.clear(); PLACES.update(places); export(f'{sys.argv[1]}/{folder}')
    json.dump({**SIZE, **landmarks_deep.SIZE}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../Assets/World/landmarks.json'), 'w'), indent=1)
