"""Layer 5, Edge of the Sea: Ireland, Scotland, Rapa Nui, Chile and Italy. Usage: edge_of_the_sea.py OUTDIR [PART ...]"""
from parts import *
from cedar_roots import blob, path, far, rill, arc
from sea import claw
PARTS.clear(); PLACES.clear(); S = 'edge_of_the_sea'
GLYPHS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'glyphs.json')))
def limb(p, w0, w1): return taper(curve(*p), np.linspace(w0, w1, 24))
def letters(a, text, x, y, size, c='dark', font='dela'):
    adv = [GLYPHS[font][ch][1] * size / 100 for ch in text]; u = x - sum(adv) / 2
    for ch, d in zip(text, adv):
        if GLYPHS[font][ch][0]: a.items.append(('fill', GLYPHS[font][ch][0], c, 0, f'translate({u:.1f} {y-size/2:.1f}) scale({size/100:.3f})'))
        u += d
    return a

# ---- Ireland
def causeway(seed, n, h):
    """Six-sided basalt columns of different heights, with the flat tops showing."""
    r = random.Random(seed); a = Art(); w = 40; P = sorted([(row, i) for row in range(2) for i in range(n - row)], key=lambda p: -p[0])
    for row, i in P:
        x = (i - (n - row) / 2) * w; k = h * (1 - .55 * abs((i + .5) / (n - row) * 2 - 1)) * r.uniform(.55, 1) + 26 * row; m = x + w / 2
        a.fill(f'M{x},6V{-k}L{x+9},{-k+9}H{x+w-9}L{x+w},{-k}V6Z', 'basalt2').fill(f'M{x+w-10},6V{-k+9}L{x+w},{-k}V6Z', 'basalt3', 0).fill(f'M{x+1},6V{-k+2}L{x+9},{-k+9}V6Z', 'basalt1', 0).fill(f'M{x},{-k}L{x+9},{-k-9}H{x+w-9}L{x+w},{-k}L{x+w-9},{-k+9}H{x+9}Z', 'cloud2' if r.random() < .6 else 'leaf2'); a.line(f'M{x+9},{-k+9}V4M{x+w-9},{-k+9}V4', .5); [a.line(f'M{x+1},{-v}l8,7h{w-18}l8,-7', .5) for v in range(18, int(k) - 22, 44)]
    return a
part('causeway_1', causeway(2, 4, 90)); part('causeway_2', causeway(5, 7, 170))
def cottage():
    a = Art(); a.fill('M-150,6V-92H150V6Z', 'white').fill('M96,6V-92H150V6Z', 'cloud2', 0); a.fill('M-168,-84C-160,-100 -140,-150 -124,-164H124C140,-150 160,-100 168,-84C150,-76 -150,-76 -168,-84Z', 'straw').fill('M-168,-84C-150,-76 150,-76 168,-84L164,-94C140,-88 -140,-88 -164,-94Z', 'shade', .6); [a.line(f'M{x*.9},-158L{x*1.16},-94', .45) for x in range(-126, 130, 18)]
    a.fill('M-132,-170H132L128,-156H-128Z', 'shade'); [a.stroke(f'M{x-8},-174L{x+8},-154M{x+8},-174L{x-8},-154', 'wood', 4) for x in range(-110, 112, 36)]; a.fill('M84,-204H116V-162H84ZM80,-212H120V-202H80Z', 'white', .9)
    a.fill('M-24,6V-72H20V6Z', 'glow_core').fill('M-24,6V-34H20V6Z', 'red').line('M-13,4V-33M-2,4V-33M9,4V-33', .5).fill('M-30,6V-78H-24V6ZM20,6V-78H26V6ZM-30,-84H26V-76H-30Z', 'red2', .7)
    for x in (-112, 62): a.fill(f'M{x},-68h48v38h-48Z', 'glow_paper').stroke(f'M{x+24},-68v38M{x},-49h48', 'white', 4).line(f'M{x},-68h48v38h-48Z', .9).fill(f'M{x-4},-30h56v7h-56Z', 'red', .7); [a.ell(x + 6 + 9 * k, -34, 6, 5, ('pinkf', 'leaf2', 'red')[k % 3], .5) for k in range(5)]
    return a
part('cottage', cottage())
part('round_tower', Art().fill('M-48,6L-36,-330H36L48,6Z', 'stone').fill('M16,6L12,-330H36L48,6Z', 'stone2', 0).fill('M-44,-326L0,-408L44,-326Z', 'stone2').fill('M-8,-200C-8,-220 12,-220 12,-200V-162H-8Z', 'dark', .8).fill('M-8,-286H4V-262H-8Z', 'dark', .8).line('M-44,-60h20M-10,-90h24M-40,-130h18M10,-140h24M-36,-236h16M8,-240h22M-34,-300h14M-4,-30h26M-24,-344H20M-14,-370H12', .5).ell(-40, 0, 20, 10, 'leaf', .6).ell(-22, 2, 16, 8, 'leaf2', .6))
def harp():
    a = Art(); a.fill('M-44,6H44V-8H-44Z', 'stone2').fill(limb(((-34, -8), (-10, -40), (24, -110), (40, -170)), 26, 14), 'gold').fill(limb(((-34, -10), (-52, -70), (-60, -130), (-46, -178)), 14, 12), 'gold').fill(taper(curve((-50, -172), (-36, -206), (0, -160), (44, -174)), np.linspace(17, 15, 24)), 'gold')
    [a.stroke(f'M{-42+11*i},{-176+(0,-3,-1,4,8,10,8)[i]}L{-24+8*i},{-18-22*i}', 'white', 1.8) for i in range(7)]; a.line('M-30,-20C-10,-46 18,-104 34,-164', .6); [a.stroke(f'M{x},{y}m-6,0a6,6 0 1,1 6,6a4,4 0 1,1 2,-6', 'gold2', 2.2) for x, y in ((-48, -150), (-50, -110), (4, -66))]; return a.ell(46, -178, 9, 9, 'gold')
part('harp', harp())
def spirals():
    a = Art(); a.poly(blob(3, 118, 58, .08) + [0, -48], 'stone').poly(blob(3, 118, 58, .08) * [.9, .6] + [10, -26], 'stone2', 0); t = np.linspace(.4, 5.2 * math.pi, 90)
    for x, y, s, g in ((-46, -58, 1, 0), (20, -66, 1, 2), (-12, -22, .8, 4), (68, -44, .8, 1)): a.fill(taper(np.stack([x + 1.75 * s * t * np.cos(t + g), y + 1.6 * s * t * np.sin(t + g)], 1), 3.2 * s + 0 * t), 'dark', 0)
    return a
part('spiral_stone', spirals())
part('sheep', Art().fill('M-34,-16V6H-26V-16ZM22,-16V6H30V-16Z', 'dark', .7).fill('M-20,-16V6H-12V-16ZM36,-16V6H44V-16Z', 'dark', .7).fill(path(np.concatenate([arc(56 * math.cos(t), -40 + 25 * math.sin(t), 17, 14, math.degrees(t) - 80, math.degrees(t) + 80, 8) for t in np.linspace(0, 6.283, 12)[:-1]])) + 'Z', 'sheep').ell(0, -40, 58, 26, 'sheep', 0).stroke('M-30,-44q8,-8 14,0M-6,-34q8,-8 14,0M14,-52q8,-8 14,0M-14,-56q6,-7 12,0', 'cream2', 3), motion=[squash(3.1, y=(.985, 1.015))])
part('sheep_head', Art().fill('M-16,-16L-32,-10L-18,-4ZM12,-16L28,-14L14,-4Z', 'dark', .8).fill('M-16,-16C-14,-30 14,-30 16,-16C18,4 10,18 0,18C-10,18 -18,4 -16,-16Z', 'dark').ell(-6, -8, 3, 3.6, 'white', 0).ell(8, -8, 3, 3.6, 'white', 0).ell(-5, -7, 1.6, 2, 'dark', 0).ell(9, -7, 1.6, 2, 'dark', 0).ell(0, -24, 16, 9, 'sheep', .8), (0, -14), motion=[sway(5, 4.3), bob(0, .015, 2.1)])

# ---- Scotland
def castle():
    a = Art(); a.poly([(-210, 8), (-190, -30), (-120, -52), (0, -46), (90, -58), (180, -34), (214, 8)], 'basalt2').fill('M60,-54C120,-50 180,-34 214,8H100Z', 'basalt3', 0)
    a.fill('M-150,-44V-200L-130,-196V-214H-112V-194H-98V-212H-80V-196H-66V-44Z', 'stone').fill('M-84,-44V-200L-66,-196V-44Z', 'stone2', 0).fill('M-66,-48V-140L-40,-150L-10,-134L20,-150L50,-138V-50Z', 'stone').fill('M50,-52V-290L62,-286V-304H80V-284H94V-302H112V-286L124,-268L130,-242L138,-230V-52Z', 'stone').fill('M106,-52V-288L112,-286L124,-268L130,-242L138,-230V-52Z', 'stone2', 0)
    [a.fill(f'M{x-6},{y}C{x-6},{y-14} {x+6},{y-14} {x+6},{y}V{y+20}H{x-6}Z', c, .7) for x, y, c in ((-112, -150, 'dark'), (-112, -100, 'dark'), (80, -240, 'dark'), (80, -180, 'glow_paper'), (80, -120, 'dark'), (112, -210, 'dark'))]; a.fill('M-26,-48V-82C-26,-104 12,-104 12,-82V-48Z', 'dark', .8)
    a.line('M-142,-170h20M-96,-130h18M-140,-84h22M60,-150h18M100,-150h22M62,-90h20M104,-100h20M-50,-110h18M24,-116h18M60,-260h16', .5); [a.ell(x, y, 17, 8, c, .6) for x, y, c in ((-170, -34, 'leaf'), (-146, -42, 'leaf2'), (150, -44, 'leaf'), (26, -50, 'leaf2'), (120, -230, 'leaf'))]; return a
part('castle', castle())
def cow():
    """A Highland cow in a long red coat, with its fringe over its eyes."""
    a = Art(); [a.fill(f'M{x-13},-60V4H{x+13}V-60Z', 'cow2') for x in (-52, 40)]; r = random.Random(3); xs = np.linspace(-92, 82, 24); low = [(x, -26 - 18 * (abs(x + 5) / 90) ** 3 + (9 if i % 2 else -9) + r.uniform(-4, 4)) for i, x in enumerate(xs)]
    a.fill(path([(-94, -100), (-84, -136), (-40, -146), (20, -142), (70, -146), (90, -120), *low[::-1]]) + 'Z', 'cow').fill(path([(-70, -132), (-20, -138), (30, -134), (66, -136), (40, -118), (-10, -112), (-60, -114)]) + 'Z', 'cow1', 0); [a.fill(f'M{x-14},-52V6H{x+14}V-52L{x+7},-44L{x},-54L{x-7},-44Z', 'cow') for x in (-70, 60)]; [a.fill(f'M{x-14},6H{x+14}V-6H{x-14}Z', 'cow2', .7) for x in (-70, 60)]
    [a.line(f'M{x},{y}q{4},14 -2,28', .55) for x, y in ((-76, -104), (-54, -84), (-34, -108), (-14, -78), (8, -104), (26, -76), (46, -106), (-60, -56), (-24, -50), (14, -50), (44, -56))]; return a
part('highland_cow', cow(), motion=[squash(3.7, y=(.99, 1.012))])
part('highland_tail', Art().fill(limb(((0, 0), (-16, 20), (-10, 50), (-16, 78)), 9, 5), 'cow', .8).fill('M-22,70C-34,96 -28,110 -18,116C-6,110 -4,92 -10,70Z', 'cow2', .8), motion=[sway(8, 2.7)], gust=True)
part('highland_head', Art().fill(limb(((-22, -40), (-60, -36), (-86, -52), (-92, -84)), 13, 3), 'cream').fill(limb(((22, -40), (60, -36), (86, -52), (92, -84)), 13, 3), 'cream').fill('M-28,-30L-62,-18L-56,-2L-26,-10ZM28,-30L62,-18L56,-2L26,-10Z', 'cow').fill('M-32,-44C-20,-58 20,-58 32,-44C36,-10 26,20 20,34C12,44 -12,44 -20,34C-26,20 -36,-10 -32,-44Z', 'cow').fill('M-20,16C-10,8 10,8 20,16C24,34 12,44 0,44C-12,44 -24,34 -20,16Z', 'blush', .8).ell(-9, 26, 4, 3, 'cow2', 0).ell(9, 26, 4, 3, 'cow2', 0).fill('M-34,-44C-20,-64 20,-64 34,-44L26,-6L20,-16L13,2L6,-12L0,6L-7,-12L-13,2L-20,-16L-27,-6Z', 'cow1').line('M-14,-46L-17,-18M0,-50V-10M14,-46L16,-18', .5), (0, -20), motion=[sway(4, 3.7), bob(0, .012, 1.9)])
def nessie():
    a = Art(); [a.fill(f'M{x-w},8C{x-w},{-h} {x+w},{-h} {x+w},8Z', 'seap2').fill(f'M{x-w*.6},-2C{x-w*.5},{-h*.62} {x},{-h*.7} {x+w*.2},{-h*.66}C{x-w*.2},{-h*.4} {x-w*.4},{-h*.2} {x-w*.4},-2Z', 'seap1', 0) for x, w, h in ((-150, 26, 30), (-84, 38, 58), (-2, 44, 74))]
    a.fill(taper(curve((70, 4), (54, -60), (110, -90), (92, -150)), np.linspace(44, 24, 24)), 'seap2').fill('M80,-150C76,-184 110,-190 128,-172C150,-168 160,-156 156,-146C140,-140 112,-138 92,-136Z', 'seap2').ell(112, -166, 4.6, 5.4, 'white', .5).ell(113, -165, 2.2, 2.8, 'dark', 0).line('M154,-148Q138,-146 124,-150', .7).fill('M90,-178L84,-194L98,-184ZM104,-184L104,-200L114,-186Z', 'seap1', .7); return a.stroke('M78,-20q14,4 22,-2M80,-48q12,4 20,-4M88,-78q10,2 18,-6', 'seap1', 4)
part('loch_monster', nessie(), (0, 6), motion=[bob(.16, .07, 4.6, 9.8), sway(1.8, 4.6)])
def lighthouse():
    a = Art(); a.fill('M-60,6C-60,-10 60,-10 60,6Z', 'stone2'); 
    for i in range(5): y0, y1 = -4 - 62 * i, -66 - 62 * i; w0, w1 = 46 - 4.4 * i, 46 - 4.4 * (i + 1); a.fill(f'M{-w0},{y0}L{-w1},{y1}H{w1}L{w0},{y0}Z', 'red' if i % 2 else 'white').fill(f'M{w0*.35},{y0}L{w1*.35},{y1}H{w1}L{w0},{y0}Z', 'red2' if i % 2 else 'cloud2', 0)
    a.fill('M-34,-314H34V-326H-34Z', 'dark').fill('M-20,-326V-372H20V-326Z', 'glow_core').stroke('M-7,-326V-372M7,-326V-372', 'dark', 3).fill('M-28,-372C-20,-396 20,-396 28,-372Z', 'red').ell(0, -394, 5, 6, 'gold', .7).stroke('M-34,-326V-342H34V-326M-20,-342V-326M20,-342V-326', 'dark', 2.6); a.fill('M-12,-4V-36C-12,-50 12,-50 12,-36V-4Z', 'wood', .9); [a.fill(f'M-6,{y}h12v18h-12Z', 'glow_paper', .8) for y in (-124, -250)]; return a
part('lighthouse', lighthouse()); part('light_beam', Art().fill('M0,-6L330,-52V52L0,6Z', 'glow_gold1', 0), motion=[squash(6.4, x=(-1, 1)), sway(2, 9)], fade=('x', .75, .05))

# ---- Rapa Nui
def moai(hat=True, eyes=True, body=True):
    a = Art()
    if body: a.fill('M-78,8C-84,-60 -72,-104 -46,-116H46C72,-104 84,-60 78,8Z', 'moai').fill('M30,-116H46C72,-104 84,-60 78,8H44C54,-50 50,-90 30,-116Z', 'moai2', 0).line('M-62,-60C-60,-30 -50,-8 -24,-4M62,-60C60,-30 50,-8 24,-4M-24,-4h48', .8)
    a.fill('M-50,-262C-54,-276 54,-276 50,-262L58,-206L52,-190C58,-150 46,-108 34,-96H-34C-46,-108 -58,-150 -52,-190L-58,-206Z', 'moai').fill('M22,-270C40,-270 52,-268 50,-262L58,-206L52,-190C58,-150 46,-108 34,-96H12C28,-130 30,-160 26,-190Z', 'moai2', 0).fill('M-46,-262C-20,-270 0,-270 14,-268L16,-226L-50,-224Z', 'moai1', 0)
    a.fill('M-58,-224C-40,-236 -18,-232 0,-226C18,-232 40,-236 58,-224L54,-208C36,-214 20,-214 11,-208L16,-150C18,-138 -18,-138 -16,-150L-11,-208C-20,-214 -36,-214 -54,-208Z', 'moai1').fill('M-54,-208C-36,-214 -20,-214 -11,-208L-14,-188C-26,-182 -42,-184 -50,-192ZM54,-208C36,-214 20,-214 11,-208L14,-188C26,-182 42,-184 50,-192Z', 'moai2', .5)
    if eyes: [a.ell(x, -198, 11, 7, 'white', .6).ell(x, -198, 5, 5, 'scoria', 0).ell(x, -198, 2, 2, 'dark', 0) for x in (-29, 29)]
    a.fill('M-26,-124C-12,-132 12,-132 26,-124C12,-114 -12,-114 -26,-124Z', 'moai2', .8).line('M-26,-124H26', .6).fill('M-58,-212C-70,-206 -70,-160 -58,-150L-52,-160V-200ZM58,-212C70,-206 70,-160 58,-150L52,-160V-200Z', 'moai', .9)
    if hat: a.fill('M-44,-266C-48,-316 48,-316 44,-266C30,-258 -30,-258 -44,-266Z', 'scoria').fill('M16,-302C36,-300 48,-290 44,-266C34,-260 26,-260 16,-260C24,-276 24,-290 16,-302Z', 'red2', 0).ell(0, -306, 18, 8, 'scoria', .8)
    return a
part('moai', moai()); part('moai_plain', moai(False, False)); part('moai_buried', Art().add(moai(False, False, False), 0, 92, 1, False, 7).fill('M-104,10C-90,-16 -50,-20 -20,-14C20,-22 70,-20 104,10Z', 'leaf').line('M-60,-4l3,-10M-30,-2l0,-10M20,-4l3,-10M56,-2l-2,-10', .5))
part('stone_platform', Art().fill('M-250,8V-34H250V8Z', 'moai2').line('M-250,-14H250M-200,-34V-14M-140,-14V8M-90,-34V-14M-30,-14V8M20,-34V-14M90,-14V8M140,-34V-14M200,-14V8', .6))

# ---- Chile
def guanaco():
    a = Art(); [a.fill(f'M{x-9},-66C{x-10},-44 {x-3},-38 {x-4},-28L{x-5},4H{x+5}L{x+4},-28C{x+4},-40 {x+10},-46 {x+10},-66Z', 'roo2') for x in (-38, 30)]; a.fill('M-64,-86C-62,-112 -20,-112 24,-108C40,-106 46,-126 44,-160L66,-164C74,-120 66,-74 42,-62C10,-48 -44,-50 -58,-62C-66,-70 -66,-78 -64,-86Z', 'roo').fill('M-56,-64C-40,-50 10,-48 42,-62C54,-68 62,-84 66,-104C56,-92 40,-78 10,-74C-20,-72 -44,-74 -60,-80C-62,-72 -60,-68 -56,-64Z', 'cream', 0); [a.fill(f'M{x-12},-72C{x-12},-46 {x-3},-40 {x-4},-28L{x-6},4H{x+6}L{x+5},-28C{x+5},-42 {x+13},-48 {x+13},-72', 'roo') for x in (-50, 42)]
    return a.fill('M-64,-92C-78,-94 -80,-82 -70,-72L-60,-78Z', 'roo2', .8)
part('guanaco', guanaco(), motion=[squash(3.4, y=(.99, 1.012))]); part('guanaco_head', Art().fill('M-10,-26C-14,-44 -10,-54 -4,-58C4,-50 4,-38 2,-28ZM6,-28C8,-44 14,-52 20,-54C22,-44 18,-32 14,-24Z', 'roo2', .8).fill('M-14,14C-18,-10 -12,-30 6,-32C22,-32 34,-22 46,-14C50,-4 44,4 32,4C20,4 14,8 10,20Z', 'roo2').fill('M46,-14C50,-4 44,4 32,4C28,4 26,2 26,-4C30,-10 38,-14 46,-14Z', 'dark', 0).ell(14, -18, 3.6, 4.4, 'dark', 0).ell(15, -19, 1.2, 1.2, 'white', 0), (0, 10), motion=[sway(5, 3.9)])
def stilt_house(c1, c2, roof_c, seed):
    """A Chiloe house on stilts, covered with wooden scales."""
    r = random.Random(seed); a = Art(); [a.fill(f'M{x-6},-70H{x+6}V8H{x-6}Z', 'bark2', .9) for x in (-84, -30, 30, 84)]; a.line('M-84,-10L-30,-62M30,-62L84,-10', 1.2).fill('M-104,-78H104V-64H-104Z', 'wood').fill('M-90,-78V-196L0,-262L90,-196V-78Z', c1).fill('M50,-78V-226L90,-196V-78Z', c2, 0)
    for j, y in enumerate(range(-96, -200, -18)): a.line('M-90,%dq9,8 18,0' % y + 't18,0' * 9, .45)
    a.fill('M-108,-184L0,-270L108,-184L98,-172L0,-250L-98,-172Z', roof_c); [a.fill(f'M{x-20},-150h40v42h-40Z', 'white', .8).fill(f'M{x-15},-145h30v32h-30Z', 'glow_paper', .5).stroke(f'M{x},-145v32M{x-15},-129h30', 'white', 3) for x in (-48, 48)]; return a.fill('M-16,-78V-138H16V-78Z', 'wood', .9).ell(0, -206, 12, 12, 'glow_paper', .8)
for i, c in enumerate((('red', 'red2', 'dark'), ('teal', 'teal2', 'red2'), ('gold', 'gold2', 'dark'))): part(f'stilt_house_{i+1}', stilt_house(*c, i))
def bells(seed, n):
    """A copihue vine: a thin stem with leaves on one side and red bells on short stalks on the other."""
    a = Art(); c = curve((0, -10), (22, 50), (-18, 120), (8, 190), n=30); a.fill(taper(c, np.linspace(6, 2.4, 30)), 'weed2', .6)
    for i in range(n):
        k = 3 + int(25 * i / n); s = 1 if i % 2 else -1; x, y = c[k]; a.fill(lock((x, y), (x - s * 18, y - 14), (x - s * 32, y - 4), (x - s * 42, y + 16), 15), ('leaf', 'pine2', 'leaf2')[i % 3], .7)
        if i % 3 == 2: continue
        u, v = x + s * 24, y + 10; a.stroke(f'M{x},{y}Q{x+s*18},{y-8} {u},{v}', 'weed2', 3).fill(f'M{u-4},{v-2}C{u-15},{v+10} {u-13},{v+28} {u-17},{v+40}L{u-8},{v+36}L{u},{v+43}L{u+8},{v+36}L{u+17},{v+40}C{u+13},{v+28} {u+15},{v+10} {u+4},{v-2}Z', 'red', .8).fill(f'M{u-7},{v+8}C{u-10},{v+18} {u-9},{v+26} {u-11},{v+34}L{u-7},{v+32}C{u-6},{v+22} {u-5},{v+14} {u-2},{v+6}Z', 'blush', 0).stroke(f'M{u},{v+36}v11', 'gold1', 2.4)
    return a
part('copihue_vine', bells(3, 8), motion=[bend(.06, 3.7, 1.5, .15)], gust=True)
part('fishing_boat', Art().fill('M-140,-56C-110,-40 100,-40 144,-66C136,-20 110,6 80,8H-90C-120,4 -136,-26 -140,-56Z', 'gold').fill('M-137,-40C-100,-22 100,-22 140,-46C138,-34 132,-22 126,-14C80,0 -90,0 -126,-14C-132,-22 -136,-32 -137,-40Z', 'teal', 0).fill('M-50,-48V-104H26V-48Z', 'white').fill('M-60,-112H36V-100H-60Z', 'red').fill('M-38,-92H-14V-70H-38ZM-6,-92H16V-70H-6Z', 'glow_paper', .8).fill('M60,-50V-150H66V-50Z', 'wood', .8).stroke('M63,-148L138,-66M63,-148L-8,-112', 'dark', 2), (0, 4), motion=[bob(.03, .035, 3.8, 6.9), sway(2, 3.8)]); letters(PARTS['fishing_boat']['art'], 'FINN', 62, -34, 19, 'dark')

# ---- Italy
def arches():
    """Part of an aqueduct that the sea has taken."""
    a = Art(); a.fill('M-230,8V-250L-200,-262L-170,-250L-140,-264H160L186,-240L230,-248V8Z', 'marb1')
    for x in (-154, 0, 154): a.fill(f'M{x-50},8V-110C{x-50},-176 {x+50},-176 {x+50},-110V8Z', 'dark'), a.fill(f'M{x+30},8V-110C{x+30},-142 {x+8},-158 {x-10},-160C{x+30},-166 {x+50},-140 {x+50},-110V8Z', 'marb3', 0); [a.line(f'M{x+50*math.cos(t):.0f},{-110+50*math.sin(t):.0f}L{x+68*math.cos(t):.0f},{-110+68*math.sin(t):.0f}', .6) for t in np.linspace(-3.14, 0, 9)]
    a.fill('M-230,-204H230V-190H-230Z', 'marb2', .8); a.line('M-230,-230H230M-190,-250V-230M-120,-262V-230M-50,-264V-230M20,-264V-230M90,-264V-230M150,-262V-230M-216,-80h26M-216,-130h24M-90,-60h24M66,-100h24M70,-40h22M206,-120h22', .5); [a.ell(x, y, 16, 8, c, .6) for x, y, c in ((-210, -254, 'weed'), (-186, -256, 'weed2'), (190, -242, 'weed'), (214, -246, 'leaf'), (76, 0, 'weed'))]; return a
part('aqueduct', arches())
def rcolumn(h, broken):
    a = Art(); a.fill('M-32,6H32V-10H-32ZM-26,-10H26V-22H-26Z', 'marb2'); a.fill(f'M-20,-22L-17,{-h}' + (f'L-8,{-h-14}L2,{-h+4}L10,{-h-8}L17,{-h+6}' if broken else 'H17') + 'L20,-22Z', 'marb1').fill(f'M8,-22L7,{-h+8}L17,{-h+8}L20,-22Z', 'marb3', 0); [a.line(f'M{x},-24L{x*.9},{-h+14}', .5) for x in (-10, 0, 10)]
    if not broken: a.fill(f'M-18,{-h}C-34,{-h-6} -34,{-h-22} -20,{-h-22}H20C34,{-h-22} 34,{-h-6} 18,{-h}Z', 'marb1').fill(f'M-34,{-h-22}H34V{-h-34}H-34Z', 'marb2', .9); [a.stroke(f'M{s*24},{-h-11}m-5,0a5,5 0 1,1 5,5', 'marb3', 2.6) for s in (-1, 1)]
    return a.ell(-26, -2, 13, 7, 'coral', .6).ell(-16, 1, 10, 6, 'coral2', .6).ell(26, 0, 12, 6, 'weed', .6)
part('sea_column', rcolumn(200, False)); part('sea_column_broken', rcolumn(110, True))
def cat_mosaic():
    """A floor made of small stones, after the guard dog of Pompeii. This one says to beware of the cat."""
    q = 7.4; W, H = 46, 36; g = 8; C = Art()
    C.fill('M0,0H368V288H0Z', 'marb1', 0).fill('M8,8H360V24H8ZM8,216H360V232H8ZM8,8H24V280H8ZM344,8H360V280H344ZM8,264H360V280H8Z', 'sea1', 0)
    C.fill('M226,208C290,212 312,186 308,146C306,122 284,118 278,136C294,142 286,178 232,176Z', 'seal', 0)
    C.fill('M136,208C128,160 146,120 160,104H208C226,124 240,160 232,208Z', 'cream2', 0).fill('M160,208V160H176V208ZM192,208V160H208V208Z', 'seal', 0).fill('M136,208V192H176V208ZM192,208V192H232V208Z', 'seal', 0)
    C.fill('M128,32L136,80C136,112 160,120 184,120C208,120 232,112 232,80L240,32L208,56H160Z', 'cream2', 0).fill('M128,32H144V40H152V48H160V64H152V72H136V64H128ZM240,32H224V40H216V48H208V64H216V72H232V64H240Z', 'seal', 0).fill('M152,72H216V96L200,120H168L152,96Z', 'seal', 0).fill('M152,72h24v16h-24ZM192,72h24v16h-24Z', 'sea3', 0).fill('M160,72h8v16h-8ZM200,72h8v16h-8Z', 'dark', 0).fill('M176,96h16v8h-16Z', 'blush', 0).fill('M152,120H216V136H152Z', 'red', 0).fill('M176,136h16v8h-16Z', 'gold', 0)
    C.fill('M40,176C56,152 80,152 96,168L112,152V200L96,184C80,200 56,200 40,176Z', 'teal', 0).fill('M56,168h8v8h-8Z', 'dark', 0)
    m = raster(C, (W * g, H * g), PAL); a = Art(); a.fill(f'M{-W*q/2-9},8V{-H*q-9}H{W*q/2+9}V8Z', 'marb3'); r = random.Random(5); names = {k: np.array([int(PAL[k][i:i + 2], 16) for i in (1, 3, 5)]) for k in ('marb1', 'sea1', 'seal', 'cream2', 'sea3', 'blush', 'red', 'teal', 'dark', 'gold')}
    for j in range(H):
        for i in range(W):
            if r.random() < .018 or (j < 5 and i - W + 9 > j + 4): continue
            c = m[j * g + 4, i * g + 4, :3] * 255; k = min(names, key=lambda n: np.abs(names[n] - c).sum()); k = {'marb1': r.choice(['marb1', 'marb1', 'cream']), 'sea1': r.choice(['sea1', 'sea1', 'teal2']), 'cream2': r.choice(['dry1', 'dry1', 'sand1']), 'seal': r.choice(['seal', 'seal', 'crust'])}.get(k, k); x, y = (i - W / 2) * q, (j - H) * q; a.fill(f'M{x+.6:.1f},{y+.6:.1f}h{q-1.2:.1f}v{q-1.2:.1f}h{-q+1.2:.1f}Z', k, 0)
    return letters(a, 'CAVE FELEM', 0, -4.9 * q, 25, 'dark')
part('cat_mosaic', cat_mosaic(), weight=2.2)
part('gondola', Art().fill('M-230,-60C-190,-20 -90,-14 20,-14C110,-14 180,-24 216,-84L230,-120L238,-84C226,-20 180,8 120,10H-90C-170,8 -214,-20 -230,-60Z', 'crust2').fill('M-206,-34C-150,-6 100,-4 196,-42C160,-10 120,-2 80,0H-90C-140,-2 -180,-14 -206,-34Z', 'red', 0).fill('M222,-104L246,-126L250,-118L240,-112L250,-108L240,-100L248,-96L236,-88Z', 'steel', .8).fill('M-60,-20C-64,-58 -40,-66 -30,-50L-24,-24ZM-10,-22V-36H60V-20Z', 'red', .9).stroke('M-190,-40L-116,-206', 'wood', 6).ell(-222, -62, 6, 6, 'gold', .7).stroke('M-20,-22H-60', 'gold', 4), (0, 4), motion=[bob(.03, .03, 4.4, 7.7), sway(1.3, 4.4)])
part('amphora', Art().fill('M-8,4C-34,-24 -36,-66 -14,-84L-12,-108H12L14,-84C36,-66 34,-24 8,4Z', 'cu2').fill('M4,-100H12L14,-84C36,-66 34,-24 8,4C18,-30 20,-60 4,-84Z', 'cu3', 0).fill('M-17,-116H17V-106H-17Z', 'cu1', .8).stroke('M-14,-102C-34,-100 -36,-80 -26,-70M14,-102C34,-100 36,-80 26,-70', 'cu3', 6).stroke('M-28,-50q7,-8 14,0q7,8 14,0q7,-8 14,0q7,8 14,0', 'cream', 3)); part('amphora_fallen', Art().add(PARTS['amphora']['art'], -46, -26, .9, False, 82).ell(-64, 2, 18, 8, 'weed', .6).ell(70, 2, 14, 7, 'coral', .6))
def lemons():
    a = Art(); c = curve((0, -10), (16, 30), (-14, 70), (4, 116), n=26); a.fill(taper(c, np.linspace(7, 2.4, 26)), 'wood', .7)
    for i in range(9): k = 3 + int(22 * i / 9); s = 1 if i % 2 else -1; x, y = c[k]; a.fill(lock((x, y), (x + s * 22, y - 16), (x + s * 38, y), (x + s * 48, y + 20), 17), ('leaf', 'pine2', 'leaf2')[i % 3], .8)
    for x, y in ((-24, 62), (22, 92), (-10, 128)): a.fill(f'M{x},{y-22}C{x+20},{y-16} {x+20},{y+12} {x+4},{y+20}L{x},{y+27}L{x-4},{y+20}C{x-20},{y+12} {x-20},{y-16} {x},{y-22}Z', 'lemon').ell(x - 6, y - 6, 4, 6, 'gold1', 0)
    return a
part('lemon_branch', lemons(), motion=[bend(.05, 3.8, 1.5)], gust=True)

# ---- the sea itself
def kelp(seed, h, c1, c2):
    r = random.Random(seed); a = Art()
    for q, col in ((-14, c2), (12, c1)):
        t = np.linspace(0, 1, 60); x = q + 13 * np.sin(t * 9 + seed + q) * t ** .4; y = 6 - h * (1 if q > 0 else .78) * t; a.fill(taper(np.stack([x, y], 1), 5 * (1 - t) + 2), col, .6)
        for k in range(5, 58, 5): s = 1 if (k // 5) % 2 else -1; L = 40 * (1 - .5 * t[k]); a.fill(lock((x[k], y[k]), (x[k] + s * L * .5, y[k] - 4), (x[k] + s * L * .9, y[k] - L * .4), (x[k] + s * L, y[k] - L * .9), 12), col, .6)
    return a
for i, (h, c) in enumerate(((130, ('weed', 'weed2')), (220, ('weed2', 'pine2')), (300, ('weed3', 'weed')))): part(f'kelp_{i+1}', kelp(i + 2, h, *c), motion=[bend(.15 + .05 * i, 4.2 + .7 * i, 1.4, .35)], gust=True)
def coral(seed, c1, c2):
    r = random.Random(seed); a = Art()
    def grow(x, y, g, L, w, d):
        u, v = x + L * math.sin(g), y - L * math.cos(g); k = c1 if d % 2 == 0 else c2; a.fill(taper(curve((x, y), (x + L * .3 * math.sin(g * .5), y - L * .35), (u - L * .2 * math.sin(g), v + L * .3), (u, v)), np.linspace(w, w * .72, 24)), k, .8).ell(u, v, w * .42, w * .42, k, .8).ell(u, v, w * .3, w * .3, k, 0)
        if d < 3: [grow(u, v, g + s * r.uniform(.35, .75), L * r.uniform(.6, .85), w * .74, d + 1) for s in (-1, 1)]
    grow(0, 8, r.uniform(-.1, .1), 44, 17, 0); return a
part('coral_1', coral(3, 'coral', 'coral2')); part('coral_2', coral(8, 'pinkf', 'pinkf2')); part('sea_fan', Art().fill('M-5,8C-6,-20 -62,-30 -66,-84C-64,-130 -20,-146 0,-146C20,-146 64,-130 66,-84C62,-30 6,-20 5,8Z', 'anem2').line('M0,4V-140M0,-20C-20,-50 -40,-60 -62,-84M0,-20C20,-50 40,-60 62,-84M0,-50C-14,-80 -28,-100 -44,-122M0,-50C14,-80 28,-100 44,-122M-40,-64C-20,-90 20,-90 40,-64M-54,-84C-26,-116 26,-116 54,-84', .6), motion=[bend(.05, 3.9, 1.3)], gust=True)
def anemone(): a = Art(); [a.fill(limb(((x * .5, -20), (x * .8, -46), (x * 1.1, -66), (x * 1.35, -86 + abs(x) * .5)), 9, 5), c, .6).ell(x * 1.35, -88 + abs(x) * .5, 5, 5, 'pearl1', .5) for x, c in zip((-44, 44, -32, 32, -20, 20, -8, 8), ('anem', 'anem', 'anem2', 'anem2', 'anem', 'anem', 'anem2', 'anem2'))]; return a.fill('M-34,8C-40,-16 -30,-34 0,-34C30,-34 40,-16 34,8Z', 'anem').line('M-20,4V-24M-7,6V-28M7,6V-28M20,4V-24', .5)
part('anemone', anemone(), motion=[bend(.06, 2.3, 1.3, .2), squash(3.7, x=(.95, 1.05))])
def sfish(c, c2): return Art().fill('M-38,0C-26,-22 6,-24 28,-5L48,-18L44,0L48,18L28,5C6,24 -26,22 -38,0Z', c).fill('M-14,-14L-6,-28L12,-16Z', c2, .8).fill('M-10,-17C-6,-4 -6,6 -11,17L-2,18C2,6 2,-6 -1,-18ZM12,-13C15,-4 15,4 12,13L20,9C22,3 22,-3 20,-9Z', c2, 0).ell(-23, -4, 4.4, 4.4, 'white', .5).ell(-23, -4, 2.2, 2.2, 'dark', 0)
for i, c in enumerate((('orange', 'white'), ('sea2', 'gold1'), ('gold', 'teal2'))): part(f'fish_{i+1}', sfish(*c), motion=[bob(.55 + .1 * i, .07, 2.7 + .4 * i, 9 + i), bend(.05, .55, 1.2, .5, 'x')])
def shoal():
    a = Art(); r = random.Random(4); [a.add(Art().fill('M-16,0C-10,-8 4,-8 11,-2L19,-7V7L11,2C4,8 -10,8 -16,0Z', ('sea3', 'steel')[i % 2], .7).ell(-9, -1, 1.8, 1.8, 'dark', 0), (i % 5) * 44 - 90 + r.uniform(-10, 10) + 20 * (i // 5), (i // 5) * 30 - 40 + r.uniform(-8, 8), 1) for i in range(15)]; return a
part('shoal', shoal(), motion=[drift(-.22, 14), bob(0, .08, 4.1), bend(.06, 1.9, 1.1, .9, 'x')])
def jelly():
    a = Art(); [a.fill(taper([(x + 7 * math.sin(t * 6 + x), 4 + L * t) for t in np.linspace(0, 1, 30)], np.linspace(5, 1.4, 30)), c, .5) for x, L, c in ((-30, 96, 'glow_jelly2'), (-14, 130, 'glow_jelly'), (2, 110, 'glow_jelly2'), (18, 138, 'glow_jelly'), (32, 90, 'glow_jelly2'))]; return a.fill('M-48,8C-52,-56 52,-56 48,8C40,0 32,0 24,8C16,0 8,0 0,8C-8,0 -16,0 -24,8C-32,0 -40,0 -48,8Z', 'glow_jelly').fill('M-32,-8C-30,-30 -14,-36 0,-36C-14,-28 -20,-18 -20,-6Z', 'white', 0).line('M-12,2C-14,-14 -10,-26 0,-34M12,2C14,-14 10,-26 0,-34', .4)
part('jellyfish', jelly(), (0, -20), motion=[squash(2.4, x=(.90, 1.06), y=(1.08, .92)), bob(.12, .32, 7.3, 11), bend(.05, 2.4, 1.3, .5)])
def octopus():
    a = Art(); [a.fill(taper(curve((x * .3, -20), (x * .9, -8), (x * 1.3, -34 if i % 2 else 10), (x * 1.7, -14 if i % 2 else 2)), np.linspace(18, 5, 24)), c) for i, (x, c) in enumerate(((-62, 'octo2'), (62, 'octo2'), (-44, 'octo'), (44, 'octo'), (-20, 'octo'), (20, 'octo')))]
    return a.fill('M-38,-20C-60,-64 -44,-122 0,-122C44,-122 60,-64 38,-20C20,-8 -20,-8 -38,-20Z', 'octo').fill('M-34,-80C-34,-106 -18,-114 -4,-114C-18,-104 -24,-90 -24,-74Z', 'coral', 0).ell(-14, -46, 10, 11, 'white', .7).ell(14, -46, 10, 11, 'white', .7).ell(-12, -45, 4.6, 6, 'dark', 0).ell(16, -45, 4.6, 6, 'dark', 0).stroke('M-6,-28q6,5 12,0', 'dark', 2.6).ell(20, -88, 6, 5, 'octo2', 0).ell(6, -98, 4, 3.4, 'octo2', 0).ell(28, -72, 4, 3.4, 'octo2', 0)
part('octopus', octopus(), motion=[squash(2.9, x=(1.02, .98), y=(.96, 1.04))])
part('crab', Art().stroke('M-30,-12L-48,-2L-52,6M-26,-6L-38,4M30,-12L48,-2L52,6M26,-6L38,4', 'red2', 5).fill('M-34,-18C-34,-42 34,-42 34,-18C30,0 -30,0 -34,-18Z', 'red').line('M-16,-24q16,-8 32,0', .5).stroke('M-10,-34V-46M10,-34V-46', 'red2', 3.4).ell(-10, -48, 5, 5, 'white', .6).ell(10, -48, 5, 5, 'white', .6).ell(-9, -48, 2.2, 2.2, 'dark', 0).ell(11, -48, 2.2, 2.2, 'dark', 0), (0, 4), motion=[bob(.35, .012, .5, 7.3), sway(3, .5)])
part('crab_claw', Art().stroke('M0,0L12,-14', 'red2', 6).fill('M8,-12C2,-30 14,-40 24,-38L20,-26L30,-32C36,-22 26,-8 8,-12Z', 'red', .9), motion=[sway(12, 1.1)])
part('seahorse', Art().fill(taper(curve((4, -66), (26, -44), (18, -20), (2, -2), n=26), np.linspace(18, 11, 26)), 'gold').fill(taper([(2 + 13 * (1 - t) * math.sin(t * 8), 2 + 10 * t + 13 * (1 - t) * (1 - math.cos(t * 8))) for t in np.linspace(0, 1, 30)], np.linspace(11, 4, 30)), 'gold', .8).fill('M10,-60C-8,-62 -14,-84 4,-92C18,-94 24,-80 18,-66ZM-4,-82L-26,-72L-24,-66L-2,-70Z', 'gold').ell(3, -80, 3, 3, 'dark', 0).fill('M26,-50L42,-46L38,-32L24,-34Z', 'orange', .7).line('M10,-50h10M14,-40h9M12,-28h9M8,-18h8', .5).fill('M4,-92L8,-104L14,-94L22,-98L20,-84Z', 'orange', .7), (6, -40), motion=[bob(.03, .10, 2.6, 5.7), sway(5, 3.3)])
def turtle(): return Art().fill('M34,-4C52,-16 72,-14 78,-2C76,10 58,14 36,8Z', 'cham').ell(64, -4, 3, 3, 'dark', 0).fill('M-40,2L-60,-4L-62,8L-40,10Z', 'cham', .8).fill('M-50,6C-46,-34 34,-38 44,4C30,18 -34,20 -50,6Z', 'cham2').line('M-22,-22L-8,-6L-22,12M-8,-6H16L28,10M16,-6L24,-22M-44,-2L-22,0', .7).fill('M-50,6C-34,20 30,18 44,4C30,10 -34,12 -50,6Z', 'dry1', .6)
part('sea_turtle', turtle(), motion=[drift(.12, 15), bob(0, .14, 5.1), sway(4, 5.1)]); part('turtle_flipper', Art().fill('M-8,-4C6,-10 14,4 6,26C-2,46 -18,58 -32,58C-24,40 -18,14 -8,-4Z', 'cham').line('M0,4C-2,22 -12,38 -22,48', .5), motion=[sway(24, 2.55)])
part('bubble', Art().ell(0, 0, 15, 15, 'ice2').ell(-5, -5, 5, 4, 'white', 0)); part('bubbles', Art().ell(-10, 4, 10, 10, 'ice2').ell(8, -10, 7, 7, 'ice2').ell(2, 16, 5, 5, 'ice2').ell(-13, 1, 3, 3, 'white', 0).ell(6, -12, 2, 2, 'white', 0), motion=[bob(.05, .16, 2.9, 1.7)])
def sea_top():
    a = Art(); L = 6 * UNIT; xs = np.linspace(-20, L + 20, 220); u = xs / L * 6.2832; a.poly([*zip(xs, 7 * np.sin(u * 4) + 3 * np.sin(u * 9 + 1)), (xs[-1], 118), (xs[0], 118)], 'sea2')
    [a.fill(taper([(x, 34 + 26 * j + 6 * math.sin(4 * x / L * 6.2832 + j * 1.4)) for x in xs], 8 + 5 * np.sin(u * 3 + j * 2)), ('sea3', 'sea1', 'sea3')[j], .4) for j in range(3)]
    for i in range(12):
        x = (i + .35) * L / 12; [a.add(claw(24, 30 + i, 3, 1), x + o, 7 * math.sin((x / L) * 25.13) + 2) for o in (-L, 0, L)]
    return a.fill(taper(list(zip(xs, 7 * np.sin(u * 4) + 3 * np.sin(u * 9 + 1) + 3)), 11 + 3 * np.sin(u * 7)), 'foam', .7)
part('sea_surface', sea_top(), period=6 * UNIT, motion=[drift(.16, 6), bob(0, .035, 3.4)])
part('sea_spout', Art().fill('M-40,-10C-30,80 -50,180 -40,300C-34,400 -56,470 -50,564H50C56,470 34,400 40,300C50,180 30,80 40,-10Z', 'sea2'), motion=[dict(type='flow', bands=6, speed=0, wobble=.5, waves=2.2, run=1.2, rough=.5, colors=['1d3f68', '4c94a0', 'd4e0cc'])], extra=rill)

# ---- the diving bell, and what sailors left
def bell():
    a = Art(); a.stroke('M0,-300V-206', 'dark', 5).fill('M-16,-214H16V-196H-16Z', 'brass2').fill('M-92,4C-96,-120 -70,-198 0,-198C70,-198 96,-120 92,4Z', 'brass').fill('M34,-190C78,-172 96,-100 92,4H58C66,-80 62,-150 34,-190Z', 'brass2', 0).fill('M-68,-60C-68,-120 -50,-164 -20,-180C-40,-150 -48,-110 -48,-60Z', 'brass1', 0).fill('M-102,-8H102V10H-102ZM-94,-70H94V-58H-94Z', 'brass2', .9)
    [a.ell(x, y, 4, 4, 'brass1', .5) for x in range(-84, 90, 24) for y in (-64, 1)]; return a.ell(0, -114, 38, 38, 'brass2').ell(0, -114, 28, 28, 'glow_glass').fill('M-20,-128A28,28 0 0,1 2,-141L-20,-104A28,28 0 0,1 -20,-128Z', 'white', 0)
part('diving_bell', bell(), (0, -300), motion=[sway(1.6, 5.3)]); part('diver_helmet', Art().fill('M-46,6C-50,-12 -40,-20 -34,-22H34C40,-20 50,-12 46,6Z', 'brass2').fill('M-42,-22C-56,-80 -30,-104 0,-104C30,-104 56,-80 42,-22Z', 'brass').fill('M16,-102C44,-92 52,-66 42,-22H26C34,-60 32,-84 16,-102Z', 'brass2', 0).ell(-4, -60, 25, 25, 'brass2').ell(-4, -60, 18, 18, 'ice4').fill('M-17,-66A18,18 0 0,1 -2,-77L-12,-54Z', 'white', 0).stroke('M-22,-60H14M-4,-78V-42', 'brass1', 3).fill('M-12,-104H12V-114H-12Z', 'brass1', .8))
part('ship_lantern', Art().stroke('M0,-10V14', 'dark', 3).stroke('M-16,34C-20,8 20,8 16,34', 'brass2', 5).fill('M-22,32H22L26,42H-26Z', 'brass').fill('M-22,42C-28,58 -28,72 -22,86H22C28,72 28,58 22,42Z', 'glow_paper').fill('M0,82C-10,78 -8,64 0,52C8,64 10,78 0,82Z', 'glow_core', 0).stroke('M-25,56H25M-25,72H25M0,42V86', 'brass2', 2.6).fill('M-26,86H26L20,98H-20Z', 'brass'), motion=[sway(4.5, 4.2)], gust=True)
part('anchor', Art().add(Art().fill('M-7,-150H7V-6H-7Z', 'iron2').fill('M-44,-128H44V-116H-44Z', 'wood').stroke('M-16,-164a16,16 0 1,0 32,0a16,16 0 1,0 -32,0', 'iron2', 8).fill('M0,10C-44,10 -66,-22 -68,-54L-84,-40L-74,-78L-42,-54L-56,-52C-50,-28 -30,-10 0,-10C30,-10 50,-28 56,-52L42,-54L74,-78L84,-40L68,-54C66,-22 44,10 0,10Z', 'iron2'), 0, -4, 1, False, 14).ell(-30, 2, 26, 9, 'weed', .6).ell(20, 4, 22, 8, 'weed2', .6))
part('bottle', Art().add(Art().fill('M-12,-44C-22,-38 -22,-30 -22,-22V22C-22,30 22,30 22,22V-22C22,-30 22,-38 12,-44V-58H-12Z', 'glass1').fill('M-10,-68H10V-54H-10Z', 'wood', .8).fill('M-12,-14H12V16H-12Z', 'cream', .7).line('M-7,-6H7M-7,1H7M-7,8H3', .5), 0, -20, 1, False, 62).fill('M-54,8C-40,-6 40,-6 58,8Z', 'sand1'))
def net():
    a = Art(); L = [curve((-110 + 44 * i, -10), (-100 + 42 * i, 50), (-80 + 32 * i, 90), (-60 + 24 * i, 130 - 14 * abs(i - 2.5))) for i in range(6)]; [a.fill(taper(c, [2.6] * 24), 'dry2', .35) for c in L]
    for k in range(3, 23, 4): a.fill(taper([c[k] + [0, 5 * math.sin(j)] for j, c in enumerate(L)], [2.6] * 6), 'dry2', .35)
    [a.ell(*(c[k] + [0, 0]), 11, 11, g, .8).ell(*(c[k] + [-3, -4]), 3, 3, 'white', 0) for c, k, g in ((L[0], 8, 'glass1'), (L[2], 16, 'glass2'), (L[4], 10, 'glass3'), (L[5], 18, 'glass1'))]; return a
part('fishing_net', net(), motion=[bend(.05, 4.6, 1.5, .1)], gust=True)
def drip(seed, n, up=False):
    r = random.Random(seed); a = Art(); s = -1 if up else 1
    for i in sorted(range(n), key=lambda i: r.random()): x = (i - (n - 1) / 2) * 32; L = r.uniform(60, 160); w = r.uniform(28, 42); a.fill(f'M{x-w/2},{-10*s}C{x-w*.3},{s*L*.4} {x-4},{s*L*.6} {x-3},{s*L}Q{x},{s*(L+6)} {x+3},{s*L}C{x+4},{s*L*.6} {x+w*.3},{s*L*.4} {x+w/2},{-10*s}Z', 'marb2').fill(f'M{x-w*.4},{-8*s}C{x-w*.24},{s*L*.4} {x-4},{s*L*.6} {x-2},{s*L*.94}C{x-1},{s*L*.6} {x-w*.06},{s*L*.4} {x-w*.06},{-8*s}Z', 'marb1', 0); [a.line(f'M{x-w*.36*(1-k)},{s*L*k}q{w*.3},{6*s} {w*.7*(1-k)},0', .45) for k in (.15, .32, .5)]
    return a
part('sea_stalactite_1', drip(2, 3)); part('sea_stalactite_2', drip(6, 5)); part('sea_stalagmite', drip(9, 3, True)); part('sea_fern', Art().add(Art(), 0, 0)); PARTS.pop('sea_fern')
def shells(): a = Art().fill('M-52,6C-60,-22 -40,-46 -26,-46C-10,-46 4,-20 -2,6Z', 'pearl1').line('M-27,6V-44M-40,4L-34,-42M-14,4L-20,-42M-50,-2L-40,-36M-4,-2L-13,-36', .5); return a.fill('M8,6C6,-10 20,-24 36,-22C54,-20 64,-6 60,6Z', 'shell1').fill('M36,-22C44,-34 38,-42 30,-40C26,-32 28,-26 36,-22Z', 'shell2', .8).line('M20,4C22,-8 32,-14 44,-12M34,4C36,-2 42,-4 50,-2', .6)
part('shells', shells())

# ---- behind the walls: the towers of Paine over the water, with a far moai row and sea stacks
def far_coast():
    a = Art(); L = 12 * UNIT; xs = np.linspace(-60, L + 60, 240); u = xs / L * 6.2832
    a.poly([(700, 0), (800, -120), (860, -150), (880, -290), (904, -320), (930, -280), (944, -170), (968, -190), (986, -350), (1016, -392), (1046, -340), (1060, -180), (1086, -200), (1100, -300), (1130, -330), (1160, -270), (1180, -140), (1290, -80), (1400, 0)], 'farsea1', .8).poly([(880, -290), (904, -320), (930, -280), (914, -262), (900, -276), (890, -258)], 'cream', .5).poly([(986, -350), (1016, -392), (1046, -340), (1026, -318), (1012, -336), (996, -316)], 'cream', .5).poly([(1100, -300), (1130, -330), (1160, -270), (1140, -262), (1126, -280), (1110, -262)], 'cream', .5)
    a.poly([(120, 0), (134, -96), (160, -130), (196, -126), (214, -84), (232, 0)], 'farsea2', .7).poly([(1500, 0), (1508, -80), (1530, -112), (1560, -104), (1574, -60), (1590, 0)], 'farsea2', .7); a.poly([(330, 0), (350, -26), (590, -26), (620, 0)], 'farsea2', .6); [a.fill(f'M{x-14},-24V-52C{x-14},-56 {x-9},-58 {x-10},-62L{x-12},-90C{x-10},-98 {x+10},-98 {x+12},-90L{x+10},-62C{x+9},-58 {x+14},-56 {x+14},-52V-24Z', 'farsea1', .5) for x in range(376, 580, 38)]
    for y, h, k, c in ((-14, 7, 6, 'farsea3'), (14, 8, 5, 'farsea4'), (44, 9, 4, 'farsea3')): a.poly([*zip(xs, y - h * np.abs(np.sin(u * k + y))), (xs[-1], 100), (xs[0], 100)], c)
    return a
part('far_coast', far_coast(), period=12 * UNIT, weight=1.8); part('far_sea_1', far(43, 'farsea1', 'farsea2', 4), period=12 * UNIT, weight=2.); part('far_sea_2', far(47, 'farsea3', 'farsea4', 5), period=12 * UNIT, weight=1.6)

# ---- an example room on the test map
def P(n, x, y, **k): place(S, n, x, y, **k)
def put_cow(x, y, s, tag, flip=False): u = s / UNIT; g = -1 if flip else 1; P('highland_tail', x - g * 88 * u, y - 122 * u, scale=s, parent=tag, flip=flip); P('highland_cow', x, y, scale=s, tag=tag, flip=flip); P('highland_head', x + g * 84 * u, y - 116 * u, scale=s, parent=tag, flip=flip)
def put_sheep(x, y, s, tag, flip=False): u = s / UNIT; g = -1 if flip else 1; P('sheep', x, y, scale=s, tag=tag, flip=flip); P('sheep_head', x + g * 60 * u, y - 48 * u, scale=s, parent=tag, flip=flip)
def put_guanaco(x, y, s, tag, flip=False): u = s / UNIT; g = -1 if flip else 1; P('guanaco_head', x + g * 54 * u, y - 168 * u, scale=s, parent=tag, flip=flip); P('guanaco', x, y, scale=s, tag=tag, flip=flip)
def put_crab(x, y, s, tag): u = s / UNIT; [P('crab_claw', x + q * 30 * u, y - 24 * u, scale=s, parent=tag, flip=q < 0) for q in (-1, 1)]; P('crab', x, y, scale=s, tag=tag)
def put_turtle(x, y, s, tag): u = s / UNIT; P('turtle_flipper', x + 20 * u, y + 6 * u, scale=s * .8, parent=tag); P('sea_turtle', x, y, scale=s, tag=tag); P('turtle_flipper', x + 26 * u, y + 8 * u, scale=s, parent=tag)
P('far_coast', 0, 6.1, depth=.35, repeat=True); P('far_coast', 0, 10.6, depth=.35, repeat=True)
for n, x, y, k in (('far_sea_2', 0, 1.0, .55), ('far_sea_2', 0, 7.7, .55), ('far_sea_1', 0, 7.9, .72)): P(n, x, y, depth=k, repeat=True)
P('cottage', 6.55, 7.02, scale=.82); P('ship_lantern', 8.7, 4.0); P('copihue_vine', 7.8, 3.98); P('sea_stalactite_1', 11.4, 4.0); P('ship_lantern', 12.7, 3.98, scale=.9); put_cow(12.7, 7.0, .72, 'cow'); put_sheep(8.05, 7.0, .62, 'sheep', True); P('causeway_1', 13.95, 7.03, scale=.8); P('lemon_branch', 5.35, 4.98)
P('moai', 15.75, 11.0, scale=.86); P('ship_lantern', 17.5, 6.98); P('fishing_net', 19.0, 6.98); P('ship_lantern', 20.9, 6.98, scale=.9); P('cat_mosaic', 18.5, 10.5, scale=.78); P('sea_column', 20.45, 11.0, scale=.95); P('sea_column_broken', 21.15, 11.0, scale=.9); P('amphora', 16.75, 11.0, scale=.8); P('kelp_2', 21.75, 11.03, scale=.9); P('kelp_1', 14.75, 11.03); P('coral_1', 19.95, 11.02, scale=.7); P('anemone', 17.3, 11.0, scale=.6); put_crab(19.4, 11.0, .6, 'crab'); P('jellyfish', 19.9, 8.4, scale=.6); P('fish_1', 16.9, 8.8, scale=.7); P('octopus', 14.0, 11.0, scale=.7)
S = 'edge_of_the_sea_more'
P('lighthouse', 1.5, 7, tag='lighthouse'); P('light_beam', 1.5, 7 - 349 / UNIT, parent='lighthouse'); P('castle', 4.5, 7, scale=.9); P('round_tower', 7, 7, scale=.9); P('harp', 8.4, 7, scale=.9); P('spiral_stone', 10, 7); [P('moai' if i == 1 else 'moai_plain', 12.4 + 1.25 * i, 7 - .24, scale=.8) for i in range(3)]; P('stone_platform', 13.65, 7); P('moai_buried', 16.4, 7); put_guanaco(18.2, 7, .9, 'guanaco'); [P(f'stilt_house_{i+1}', 20.2 + 1.55 * i, 7, scale=.95) for i in range(3)]
P('aqueduct', 2, 10.4, scale=.95); P('gondola', 5.6, 10.4, scale=.85); P('fishing_boat', 8.2, 10.4, scale=.9); P('loch_monster', 10.6, 10.4, scale=.9); P('causeway_2', 13, 10.4); P('diving_bell', 15, 10.4 - 300 / UNIT); P('diver_helmet', 16.4, 10.4); P('anchor', 17.6, 10.4); P('bottle', 18.6, 10.4); put_turtle(20, 9.6, 1, 'turtle'); P('seahorse', 21.4, 9.8); P('kelp_3', 22.2, 10.4); P('coral_2', 23, 10.4); P('sea_fan', 24, 10.4, scale=.9)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
