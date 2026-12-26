"""The rest of the town: homes, workshops and small things that no repair names, each as a ruin and as a home.

NAME_ruin and NAME_home have the same pivot and scale and come from one drawing, as the 21 repairs do in village_repairs.py.
street.py says where they stand and which repair brings each of them back. Things without the two endings are always there.
"""
import village_repairs as R
from village_repairs import House, V, finish, thatch, cloth, pick, UNIT
from parts import *
KEPT = dict(PARTS), dict(PLACES)

HOMES = {}
def both(name, draw, w=2.7, **k):
    HOMES[name] = draw; [part(f'{name}_{"home" if m else "ruin"}', draw(m), weight=w, **k) for m in (False, True)]
def boards(a, x0, y0, x1, y1, c='wood', gap=17):
    """A wall of upright boards. A few are gone while it is a ruin."""
    a.rect(x0, y0, x1, y1, c)
    for x in range(int(x0) + gap, int(x1), gap): a.line(f'M{x},{y0+2}V{y1-1}', .45)
    if not a.m: [a.rect(x, y0 + a.r.uniform(8, 40), x + gap - 4, y1 - a.r.uniform(0, 24), 'crust2', .4) for x in a.r.sample(range(int(x0) + 3, int(x1) - gap, gap), 2)]
    return a
def slats(a, x, y, w, h, n=9):
    """A townhouse window behind narrow upright bars."""
    a.rect(x, y, x + w, y + h, 'glow_paper' if a.m else 'pane2'); [a.rect(x + w * (i + .25) / n, y, x + w * (i + .75) / n, y + h, 'wood2', 0) for i in range(n)]
    if not a.m: a.fill(taper([(x - 6, y + h * .2), (x + w + 6, y + h * .8)], [11, 11]), 'wood', .8)
    a.line(f'M{x},{y}h{w}v{h}h{-w}Z'); return a
def hung(a, x, y, w, h, c, text=None, fg='white'):
    """A short door curtain that is part of the house. Torn while it is a ruin."""
    if a.m: a.rect(x - w / 2, y, x + w / 2, y + h, c, .8).line(f'M{x},{y+h*.4}V{y+h}', .6)
    else: a.fill(f'M{x-w/2},{y}H{x+w/2}L{x+w*.4},{y+h*.5}L{x+w*.22},{y+h*.35}L{x+w*.1},{y+h}L{x-w*.2},{y+h*.6}L{x-w*.4},{y+h*.9}Z', c, .8)
    if text and a.m: a.letters(text, x, y + h * .5, h * .62, fg)
    return a

def row_house(m):
    """Three homes under one long roof."""
    a = House(m, 61).base(238); a.walls(222, -158, 46)
    for i, x in enumerate((-150, 0, 150)): a.door(x - 24, 50, 116); a.window(x + 12, -132, 46, 62, 2, 3); hung(a, x - 24, -130, 52, 26, ('noren', 'red2', 'teal2')[i])
    a.posts((-222, -74, 76, 222), -164); a.roofed(0, -240, -154, 176, 258, 26, [(-.55, .5, .08, .2), (.2, .45, .07, .2), (.72, .6, .07, .18)], 'stone2', 'stone')
    a.crack(-90, -156, 80, 60).crack(210, -150, 110, 60); return finish(a.moss([(-190, -14, 70), (70, -14, 50), (-60, -246, 70), (110, -246, 50)]), .5)
both('row_house', row_house)
def townhouse(m):
    """Narrow, two floors, with barred windows."""
    a = House(m, 62).base(108); a.walls(92, -168, 0); slats(a, -84, -132, 84, 96, 10); a.door(44, 62, 132); hung(a, 44, -148, 66, 34, 'noren'); a.posts((-92, 6, 92), -174)
    a.rect(-78, -286, 78, -232, 'plaster'); slats(a, -62, -278, 54, 34, 7); slats(a, 8, -278, 54, 34, 7); a.roofed(0, -238, -164, 80, 126, 13, [(.4, .5, .15, .22)]); a.roofed(0, -352, -278, 44, 108, 11, [(-.4, .55, .18, .2)])
    a.crack(-80, -284, 70, 50).crack(84, -160, 100, 80); return finish(a.moss([(-60, -14, 60), (40, -358, 40)]), -1)
both('townhouse', townhouse)
def sake_shop(m):
    """A brewer's shop: a ball of cedar twigs over the door and casks outside."""
    a = House(m, 63).base(140); a.walls(122, -182, 0); slats(a, -112, -146, 92, 82, 11); a.rect(-116, -62, -16, -14, 'wood').door(48, 86, 142); a.posts((-122, -8, 122), -188); a.roofed(0, -274, -178, 78, 160, 15, [(-.4, .5, .14, .2), (.55, .4, .1, .16)])
    a.sign('酒', -62, -214, 40, 'wood', 'trim'); a.ell(22, -170, 24, 23, 'pine2' if m else 'strawd'); [a.line(f'M{22+18*math.cos(t):.0f},{-170+17*math.sin(t):.0f}l{5*math.cos(t):.0f},{5*math.sin(t):.0f}', .6) for t in np.linspace(0, 6, 12)]
    for x, y in ((92, -4), (128, -4), (110, -48)): a.fill(f'M{x-19},{y+8}C{x-23},{y-8} {x-23},{y-24} {x-19},{y-36}H{x+19}C{x+23},{y-24} {x+23},{y-8} {x+19},{y+8}Z', 'cream', .8).stroke(f'M{x-20},{y-26}H{x+20}M{x-20},{y-2}H{x+20}', 'straw', 3).ell(x, y - 14, 7, 7, 'red', 0) if m or y > -10 else None
    a.crack(110, -176, 95, 70); return finish(a.moss([(-90, -14, 60), (-20, -280, 60)]), 1)
both('sake_shop', sake_shop)
def farmhouse(m):
    """A steep, thick straw roof with a small attic window."""
    a = House(m, 64).base(172); a.walls(150, -128, 40); a.door(-40, 74, 100); a.window(20, -112, 96, 54, 4, 2); a.rect(-132, -110, -92, -54, 'wood', .8); a.posts((-150, -84, 6, 150), -134); thatch(a, -330, -118, 36, 196, (-58, -200, 26))
    a.fill('M-26,-222L0,-262L26,-222Z', 'crust2' if not m else 'glow_paper', .9).line('M-14,-226V-240M0,-226V-256M14,-226V-240', .6); a.crack(120, -124, 100, 50); return finish(a.moss([(-120, -14, 70), (70, -190, 60), (110, -14, 50)]), 1)
both('farmhouse', farmhouse)
def fisher_hut(m):
    """Grey boards, a plank roof held down with stones, floats on the wall."""
    a = House(m, 65); a.rect(-104, -10, 104, 6, 'stone'); boards(a, -90, -138, 90, -8); a.door(-36, 58, 106, -8); a.window(18, -112, 50, 42, 2, 2)
    a.fill('M-124,-124L-92,-196H92L124,-124Z', 'wood2', 1.); [a.line(f'M{-92+184*i/9:.0f},-196L{-124+248*i/9:.0f},-124', .6) for i in range(1, 9)]
    if not m: a.fill('M20,-176L58,-172L66,-140L30,-146Z', 'crust2', .8)
    [a.ell(x, y, 11, 7, 'stone2', .7) for x, y in ((-70, -170), (-20, -174), (84 if m else 0, -168), (-96, -142), (-40, -140), (6, -142), (88, -140))]
    if m: a.stroke('M76,-104C84,-90 84,-70 78,-56', 'straw', 3); [a.ell(80, y, 9, 9, c, .7) for y, c in ((-96, 'red'), (-76, 'teal'), (-57, 'orange'))]
    return finish(a.moss([(-70, -10, 50), (60, -10, 40)]), -1.6)
both('fisher_hut', fisher_hut)
def net_loft(m):
    """A tall shed on posts, with fish drying below and nets kept above."""
    a = House(m, 66); [a.rect(x - 7, -196, x + 7, 6, 'wood2', .9) for x in (-96, -32, 32, 96)]; a.stroke('M-96,-10L-32,-110M96,-10L32,-110', 'wood', 7)
    for y in (-132, -76): a.stroke(f'M-104,{y}H104', 'straw', 4); [a.add(R.fish('sea3' if (x // 26) % 2 else 'cream2'), x, y + 24, .36, False, 90) for x in range(-78, 90, 26) if m]
    boards(a, -108, -262, 108, -178); a.rect(-34, -250, 34, -178, 'crust2'); a.fill('M-34,-182C-20,-200 20,-200 34,-182C30,-150 -28,-150 -34,-182Z', 'straw' if m else 'shade', .7).line('M-24,-190L10,-158M-8,-194L24,-162M10,-194L-22,-160M26,-188L-6,-156', .4)
    a.roofed(0, -336, -254, 66, 136, 12, [(.35, .5, .15, .22)]); return finish(a.moss([(-60, -342, 40), (96, 0, 40)]), 1.8)
both('net_loft', net_loft)
def gable_shop(m, text='米', seed=67, curtain='red2'):
    """A shop with its gable to the street and its trade on a round sign."""
    a = House(m, seed).base(122); a.fill('M-104,-14V-190L0,-262L104,-190V-14Z', 'wall'); a.rect(-104, -70, 104, -14, 'wood'); [a.line(f'M{x},-68V-15', .4) for x in range(-92, 104, 15)]
    a.stroke('M-104,-150H104M0,-150V-254M-58,-150V-222M58,-150V-222', 'wood2', 7); a.door(-34, 92, 124); hung(a, -34, -142, 96, 38, curtain); a.window(34, -138, 58, 62, 3, 3)
    a.fill('M-136,-176L-10,-272H10L136,-176L124,-160L0,-250L-124,-160Z', 'tile', 1.).line('M-120,-172L0,-262L120,-172', .6); a.posts((-104, 104), -190); a.ell(0, -196, 27, 27, 'cream', .9).letters(text, 0, -196, 33)
    a.crack(84, -186, 100, 70).crack(-90, -146, 80, 50); return finish(a.moss([(70, -14, 60), (-90, -186, 40)]), -1.2)
both('rice_shop', gable_shop); both('paper_shop', lambda m: gable_shop(m, '紙', 68, 'teal2'))
def inn(m):
    """Two floors with a railing all along the upper one."""
    a = House(m, 69).base(168); a.walls(150, -172, 48); a.door(0, 84, 134); hung(a, 0, -152, 92, 38, 'noren', '宿'); [a.window(x, -142, 74, 64, 3, 3) for x in (-134, 60)]; a.posts((-150, -52, 52, 150), -178); a.rect(-134, -300, 134, -232, 'plaster'); [a.window(x, -294, 58, 46, 3, 2) for x in (-126, -62, 4, 68)]
    a.roofed(0, -240, -168, 138, 190, 19, [(-.62, .5, .1, .2)], 'boot2', 'shade'); a.rect(-146, -252, 146, -245, 'red', .7).rect(-146, -232, 146, -226, 'red', .7); [a.rect(x - 2.5, -250, x + 2.5, -228, 'red', .4) for x in range(-140, 146, 20) if m or x % 60]; a.roofed(0, -372, -294, 88, 168, 17, [(.42, .5, .12, .2)], 'boot2', 'shade')
    a.crack(-130, -168, 80, 60).crack(120, -290, 100, 40); return finish(a.moss([(-100, -14, 70), (110, -14, 50), (30, -378, 60)]), .8)
both('inn', inn)
def timber_shed(m):
    """An open shed for wood and tools."""
    a = House(m, 70); a.rect(-124, -6, 124, 6, 'stone'); a.rect(-110, -150, 110, -6, 'crust2')
    for r in range(4 if m else 2): [a.ell(-88 + 27 * i + 13 * (r % 2), -20 - 24 * r, 13, 12, 'cu1', .8).ell(-88 + 27 * i + 13 * (r % 2), -20 - 24 * r, 6, 5.5, 'straw', .4) for i in range(4 - r // 2)]
    [a.fill(taper([(44 + 13 * i, -6), (30 + 15 * i, -138)], [9, 9]), ('straw', 'cu1', 'wood')[i % 3], .7) for i in range(5 if m else 2)]; a.posts((-110, 0, 110), -156, 11, -6); a.fill('M-136,-138L-120,-196H112L136,-138Z', 'straw' if m else 'wood', 1.); [a.line(f'M{-120+232*i/11:.0f},-196L{-136+272*i/11:.0f},-138', .5) for i in range(1, 11)]
    return finish(a.moss([(-60, -200, 60), (80, -6, 50)]), -1.8)
both('timber_shed', timber_shed)
def pavilion(m):
    """A tea room with a round window and a bark roof that turns up at its corners."""
    a = House(m, 71).base(126); a.walls(104, -156, 0); a.ell(-40, -90, 40, 40, 'glow_paper' if m else 'pane').stroke('M-80,-90H0M-40,-130V-50', 'wood2', 4).ell(-40, -90, 40, 40, 'wood2', 0) if False else a.ell(-40, -90, 42, 42, 'wood2').ell(-40, -90, 35, 35, 'glow_paper' if m else 'pane', .6).stroke('M-75,-90H-5M-40,-125V-55M-65,-114H-15M-65,-66H-15', 'wood2', 3)
    a.door(54, 60, 116); a.posts((-104, 14, 104), -162); a.roofed(0, -246, -152, 34, 146, 14, [(.45, .55, .12, .2)], 'cu3', 'cu2'); a.ell(0, -256, 10, 12, 'gold'); a.crack(-96, -154, 70, 60); return finish(a.moss([(80, -14, 60), (-50, -214, 50)]), 1)
both('pavilion', pavilion)
def town_gate(m):
    """A roofed gate that stands over the street."""
    a = House(m, 72)
    for s in (-1, 1): a.rect(s * 112 - 13, -230, s * 112 + 13, 6, 'red' if m else 'wood').rect(s * 112 - 18, -14, s * 112 + 18, 6, 'stone')
    a.rect(-146, -238, 146, -218, 'red' if m else 'wood').rect(-130, -196, 130, -182, 'wood2'); a.rect(-32, -226, 32, -188, 'wood').letters('祭', 0, -207, 30, 'trim'); a.roofed(0, -318, -236, 112, 182, 20, [(-.45, .5, .1, .2), (.5, .45, .1, .18)]); a.crack(110, -170, 95, 80); return finish(a.moss([(-112, 0, 40), (60, -324, 60)]), -1)
both('town_gate', town_gate)

# ---- small things in two states
def well(m):
    a = House(m, 73); a.rect(-34, -150, -26, -30, 'wood2').rect(26, -150, 34, -30, 'wood2'); a.fill('M-40,6V-40H40V6Z', 'stone'); [a.line(d, .5) for d in ('M-40,-24H40M-40,-8H40M-14,-40V-24M16,-40V-24M0,-24V-8M-26,-24V-8M26,-24V-8M-14,-8V6M16,-8V6')]; a.fill('M-46,-48H46V-38H-46Z', 'stone2', .9); a.fill('M-62,-146L-34,-184H34L62,-146Z', 'straw', 1.).line('M-20,-184L-34,-146M0,-184V-146M20,-184L34,-146', .5); a.rect(-32, -128, 32, -120, 'wood', .8)
    if m: a.stroke('M0,-122V-84', 'straw', 3).fill('M-12,-84H12L9,-60H-9Z', 'cu2', .8)
    else: a.fill('M44,2L58,-20L78,-8L64,12Z', 'cu2', .8)
    return finish(a.moss([(-20, -40, 50), (30, 0, 50)]), 0 if m else 3)
both('well', well)
def bridge(m):
    """The rail of a flat bridge, two and a half tiles long. Its deck is at 0."""
    a = House(m, 74); w = 176; c = 'red' if m else 'wood'
    for x in (-w, -w / 3, w / 3, w):
        if not m and x == w / 3: continue
        a.rect(x - 7, -66, x + 7, 10, c, .9); a.fill(f'M{x-9},-66C{x-10},-80 {x-3},-80 {x},-90C{x+3},-80 {x+10},-80 {x+9},-66Z', 'gold' if m else 'ag3', .8)
    if m: a.rect(-w, -56, w, -46, c, .8).rect(-w, -30, w, -23, c, .7)
    else: a.rect(-w, -56, -w / 3 + 30, -46, c, .8).fill(taper([(-w / 3, -28), (w * .55, 2)], [9, 9]), c, .8).rect(w * .5, -54, w, -45, c, .8)
    return finish(a.moss([(-w + 20, 0, 40)]), 0)
both('bridge', bridge)
def fence(m):
    a = House(m, 75); n = 13
    for i in range(n):
        x = -140 + 280 * i / (n - 1); h = 62 + 5 * (i % 2)
        if m or i % 5 != 2: a.fill(taper([(x, 6), (x + (0 if m else a.r.uniform(-14, 14)), -h if m else -h * a.r.uniform(.5, 1))], [9, 9]), 'straw', .7)
    for y in (-46, -20): a.stroke(f'M-146,{y}H{146 if m else 20}', 'cu3', 4)
    return finish(a, 0)
both('fence', fence)
def beds(m):
    """A kitchen garden: rows of radish and greens, or only weeds."""
    a = House(m, 76); a.fill('M-120,8V-8Q0,-18 120,-8V8Z', 'root', .8)
    for i in range(8):
        x = -98 + 28 * i
        if m: [a.fill(lock((x, -8), (x + s * 6, -26), (x + s * 14, -34), (x + s * 20, -28), 10), ('leaf2', 'leaf')[i % 2], .6) for s in (-1, 1)]; a.fill(lock((x, -8), (x - 2, -28), (x + 2, -38), (x + 1, -46), 10), 'leaf2', .6).ell(x, -9, 7, 6, 'white' if i % 2 else 'orange', .7)
        elif i % 3: a.stroke(f'M{x},-8Q{x+4},-20 {x+12},-24M{x},-8Q{x-3},-18 {x-9},-20', 'strawb', 3)
    return finish(a, 0)
both('garden', beds)
def net_rack(m):
    a = House(m, 77); [a.fill(taper([(s * 84, 6), (s * 66, -140)], [10, 9]), 'wood', .9) for s in (-1, 1)]; a.fill(taper([(-84, -130), (84, -130 if m else -92)], [9, 9]), 'wood', .9); y1 = -24 if m else -60
    a.fill(f'M-72,-126H70L{60 if m else 10},{y1}Q0,{y1+22} -62,{y1}Z' if m else 'M-72,-126L20,-108L-10,-50Q-40,-30 -66,-52Z', 'sea3', .7); [a.line(f'M{x},{-126 if m else -112}L{x-28},{y1+6}M{x-28},{-126 if m else -112}L{x},{y1+6}', .35) for x in range(-40, 66 if m else 10, 20)]
    if m: [a.ell(x, y1 + 8 - abs(x) * .1, 7, 6, 'orange', .7) for x in range(-50, 56, 20)]
    return finish(a, 0)
both('net_rack', net_rack)
def crane(m):
    """A wooden harbour crane with its hook over the water side."""
    a = House(m, 78); a.fill('M-50,6L-12,-170H12L50,6H34L4,-140H-4L-34,6Z', 'wood').rect(-40, -60, 40, -50, 'wood', .8); a.fill(taper([(-60, -150), (120, -262 if m else -130)], [14, 10]), 'wood2', 1.); a.fill('M-84,-164H-48V-128H-84Z', 'stone', .9)
    if m: a.stroke('M116,-258V-120', 'straw', 3).fill('M92,-120H140V-84H92Z', 'cu1', .9).line('M92,-102H140M116,-120V-84', .5)
    else: a.stroke('M112,-134C108,-90 116,-60 104,-20', 'straw', 3)
    return finish(a.moss([(-40, 0, 40)]), 0 if m else -3)
both('crane', crane)
def far_row(seed):
    """Roofs a lane or two behind the street, in the colours of distance. The feet are hidden by what stands in front."""
    def draw(m):
        r = random.Random(seed); a = Art(); x = -270
        while x < 230:
            w = r.uniform(96, 176); h = r.uniform(74, 136); t = r.uniform(40, 62); c = ('far2', 'far1')[r.random() < .4]; q = 0 if m else r.uniform(-2.5, 2.5); b = Art(); b.fill(f'M{-w/2},30V{-h}H{w/2}V30Z', 'far4' if m else 'far3', .7).fill(f'M{-w*.36},{-h-t}H{w*.36}Q{w*.44},{-h-t*.25} {w*.62},{-h+7}H{-w*.62}Q{-w*.44},{-h-t*.25} {-w*.36},{-h-t}Z', c, .8)
            [b.line(f'M{w*.36*k:.0f},{-h-t}Q{w*.42*k:.0f},{-h-t*.25:.0f} {w*.6*k:.0f},{-h+6}', .3) for k in np.linspace(-.8, .8, 7)]
            for k in range(int(w // 34)): u = -w / 2 + 14 + 32 * k; lit = r.random() < .75; b.fill(f'M{u},{-h+20}h18v22h-18Z', 'glow_paper' if m and lit else 'far1', .4)
            if r.random() < .7 and not m: b.fill(f'M{-w*.1},{-h-t*.7}L{w*.14},{-h-t*.62}L{w*.09},{-h-t*.25}L{-w*.13},{-h-t*.32}Z', 'crust2', 0)
            a.add(b, x + w / 2, 0, 1, False, q); x += w * r.uniform(1., 1.3)
        return a
    return draw
for i in range(3): both(f'far_row_{i+1}', far_row(80 + i), 1.7)

# ---- small things that are always there
def block(a, r, x0, x1, y, h, c=None):
    """One stone of a wall, with light on its upper edge and shade on its lower right. The same as in the terrace."""
    c = c or r.choice(('ter1', 'ter1', 'ter2', 'ter3', 'ter4', 'ter5')); w, k, q = x1 - x0, y + h, r.uniform(-1.6, 1.6)
    a.fill(f'M{x0+1:.1f},{y+4:.1f}Q{x0+w*.1:.1f},{y+1:.1f} {x0+w/2:.1f},{y+1+q:.1f}Q{x1-w*.1:.1f},{y+1:.1f} {x1:.1f},{y+5:.1f}Q{x1+2:.1f},{y+h/2:.1f} {x1-1:.1f},{k-3:.1f}Q{x0+w/2:.1f},{k+q:.1f} {x0+2:.1f},{k-3:.1f}Q{x0-2:.1f},{y+h/2:.1f} {x0+1:.1f},{y+4:.1f}Z', c, .55)
    a.fill(f'M{x0+3:.1f},{y+8:.1f}Q{x0+w*.12:.1f},{y+3.4:.1f} {x0+w/2:.1f},{y+3.4+q:.1f}Q{x1-w*.2:.1f},{y+3.4:.1f} {x1-w*.12:.1f},{y+5:.1f}Q{x0+w*.5:.1f},{y+7+q:.1f} {x0+6:.1f},{y+13:.1f}Z', 'terl', 0)
    return a.fill(f'M{x1-1.5:.1f},{y+h*.4:.1f}Q{x1:.1f},{y+h*.7:.1f} {x1-2.5:.1f},{k-4:.1f}Q{x0+w/2:.1f},{k-1.5+q:.1f} {x0+w*.2:.1f},{k-4:.1f}Q{x0+w*.7:.1f},{k-6:.1f} {x1-1.5:.1f},{y+h*.4:.1f}Z', 'terd', 0)
PAL.update(dict(brook='#5b8a9c', brook1='#3f6d8c', brook2='#2b5479', koi='#f1e3c4', koi1='#cf5a34', koi2='#c9b592'))
def canal():
    """The bed of a brook: water that darkens downward between two banks of stone, and a bottom of pebbles."""
    r = random.Random(6); a = Art(); side = lambda y: 168 - 60 * max(0, y / 146) ** 3; floor = lambda x: 146 - 26 * abs(x / 130) ** 2.4
    low = lambda y: 'M' + 'L'.join(f'{x:.1f},{v:.1f}' for x, v in [(x, y - 3 * abs(math.sin(x / 31 + y)) if y > 0 else y) for x in np.linspace(-side(y), side(y), 80)] + [(side(v), v) for v in np.linspace(y, 122, 12)] + [(x, floor(x)) for x in np.linspace(118, -118, 40)] + [(-side(v), v) for v in np.linspace(122, y, 12)]) + 'Z'
    a.fill(low(-4), 'brook', .9).fill(low(36), 'brook1', 0).fill(low(80), 'brook2', 0)
    for x, h in ((-112, 46), (-98, 62), (-86, 38), (84, 50), (97, 66), (112, 40)): a.fill(taper(curve((x, 126), (x - 7, 126 - h * .4), (x + 8, 126 - h * .7), (x - 2, 126 - h)), 8 * np.sin(np.linspace(.6, 3.05, 24))), ('pine2', 'leaf', 'leaf2')[int(h) % 3], .45)
    for k, x in enumerate(np.linspace(-118, 118, 17)): y = floor(x); w = r.uniform(9, 13); a.ell(x, y, w, w * .78, r.choice(('ter1', 'ter2', 'ter3', 'ter4')), .6).fill(f'M{x-w*.7:.1f},{y-1:.1f}C{x-w*.5:.1f},{y-w*.75:.1f} {x+w*.3:.1f},{y-w*.75:.1f} {x+w*.5:.1f},{y-w*.4:.1f}C{x:.1f},{y-w*.4:.1f} {x-w*.4:.1f},{y-w*.2:.1f} {x-w*.7:.1f},{y-1:.1f}Z', 'terl', 0)
    for g in (-1, 1):
        for y, h, u, v in ((92, 36, 118, 158), (62, 33, 138, 174), (30, 34, 144, 184), (-4, 36, 138, 186)): v += r.uniform(-4, 3); u += r.uniform(-4, 4); block(a, r, min(g * u, g * v), max(g * u, g * v), y, h)
        for u, q in ((-9, 6), (9, 6), (0, 8)): a.ell(g * 160 + u, 32, q, q * .6, 'leaf2' if u else 'leaf', .45)
    return a
part('canal', canal())
part('canal_lines', Art().fill(''.join(taper([(x + w * t, y + 2.6 * math.sin(3 * t + x)) for t in np.linspace(-1, 1, 14)], 4.2 * (1 - np.linspace(-1, 1, 14) ** 2) + .3) for x, y, w in ((-92, 38, 30), (-14, 32, 38), (78, 40, 34), (-52, 52, 20), (34, 54, 26), (104, 62, 16), (-104, 74, 14))), 'foam', 0), motion=[bob(.05, .012, 3.1, 4.7)])
def koi(patches):
    """A carp seen from the side, 62 long, with its nose to the right."""
    a = Art().fill('M-20,1C-30,-6 -34,-15 -43,-13C-39,-5 -38,3 -45,13C-34,12 -28,7 -20,3Z', 'koi', .6).fill('M-6,-9C-4,-18 8,-18 14,-10Z', 'koi2', .5).fill('M-24,1C-14,-12 10,-15 22,-6C26,-3 27,1 23,4C10,13 -12,11 -24,1Z', 'koi', .7).fill('M-22,3C-10,12 10,12 23,4C10,7 -8,8 -22,3Z', 'koi2', 0)
    for q in patches: a.fill(q, 'koi1', 0)
    return a.fill('M6,6C4,13 -3,16 -8,15C-6,10 -2,7 0,6Z', 'koi', .5).ell(17, -3, 1.9, 1.9, 'dark', 0).line('M10,-7C8,-2 8,2 10,6M-33,-7l8,6M-35,6l9,-5', .4)
A = koi(('M-16,-5C-8,-12 -2,-12 2,-10C0,-4 -10,0 -16,-5Z', 'M10,-11C16,-11 21,-7 23,-5C18,-3 11,-5 10,-11Z')); B = koi(('M-22,0C-12,-11 14,-14 22,-6C10,-2 -6,-4 -22,0Z',))
part('canal_koi', Art().add(A, -58, 84, .95, False, -4).add(B, 46, 104, 1.05, True, 3), motion=[bob(.17, .03, 3.9, 11)]); part('canal_koi_2', Art().add(koi(('M-10,-8C-4,-13 6,-13 8,-10C6,-4 -6,-2 -10,-8Z',)), 0, 0, .8, True, -5), motion=[bob(.26, .025, 4.6, 14)])
part('bridge_deck', Art().fill('M-184,0H184V17H-184Z', 'wood', 1.).line(''.join(f'M{x},1V16' for x in range(-168, 180, 21)), .6).fill('M-184,17H184V25H-184Z', 'wood2', .8))
def willow():
    a = Art(); c = curve((0, 6), (-14, -90), (18, -150), (4, -230)); a.fill(taper(c, np.linspace(30, 12, 24)), 'bark'); [a.fill(taper(curve((4, -200), (x * .4, -240), (x * .8, -262), (x, -246)), np.linspace(12, 4, 24)), 'bark', .8) for x in (-96, -44, 54, 104)]; return a
def strands(seed, w):
    """Hanging twigs: a dark mass behind, and slender leaves over it that catch the light where they please."""
    r = random.Random(seed); a = Art(); C = []
    for i in range(6): x = (i - 2.5) * w / 6; h = r.uniform(92, 182) * (1 - .07 * abs(i - 2.5)); C.append((curve((x * .5, 2), (x * 1.1, -10 + abs(x) * .2), (x * 1.25 + r.uniform(-5, 5), h * .6), (x * 1.15 + r.uniform(-4, 4), h)), h))
    for c, h in C: a.fill(taper(c, 5 + 11 * np.sin(np.linspace(.5, 3.05, len(c)))), 'leaf', .7)
    for c, h in C: a.fill(taper(c, 3.5 + 10 * np.sin(np.linspace(.5, 3.05, len(c)))), 'leaf', 0)
    for c, h in C:
        y, g = r.uniform(2, 12), 1
        while y < h - 4:
            x, v = c[min(int(y / h * len(c)), len(c) - 1)]; L, d = r.uniform(17, 27), r.uniform(5, 10); a.fill(lock((x, v), (x + g * d * .8, v + L * .2), (x + g * d, v + L * .6), (x + g * d * .7, v + L), 6), r.choice(('leaf2', 'leaf2', 'pine2', 'willow')), .3); y += r.uniform(8, 17); g = -g if r.random() < .75 else g
    return a
PAL['willow'] = '#a3ac74'
part('willow_trunk', willow(), motion=[bend(.02, 6.1, 2)]); [part(f'willow_{i+1}', strands(90 + i, w), motion=[bend(.20, 4.1 + .7 * i, 1.5, .3)], gust=True) for i, w in enumerate((62, 74))]
def persimmon():
    a = Art(); a.fill(taper(curve((0, 6), (10, -60), (-12, -110), (6, -170)), np.linspace(20, 8, 24)), 'bark'); B = [((2, -110), (-40, -140), (-70, -150), (-92, -190)), ((2, -130), (40, -150), (62, -176), (92, -180)), ((5, -165), (-6, -200), (-20, -220), (-28, -244)), ((5, -165), (24, -200), (36, -214), (52, -238))]
    for q in B: a.fill(taper(curve(*q), np.linspace(9, 3, 24)), 'bark', .8)
    r = random.Random(7)
    for q in B: c = curve(*q); [a.fill(lock((x, y), (x + s * 8, y - 8), (x + s * 18, y - 6), (x + s * 24, y + 2), 12), ('leaf2', 'leaf', 'orange')[r.randrange(3)], .5) for x, y in c[8::4] for s in (-1, 1)]; [a.ell(x + r.uniform(-8, 8), y + 13, 9, 8.5, 'orange', .8).ell(x, y + 6, 3, 2, 'leaf', 0) for x, y in c[10::6]]
    return a
part('persimmon', persimmon(), motion=[bend(.02, 5.2, 1.7)], gust=True)
def camellia(R, c, dark):
    """A camellia seen a little from the side: round petals folded over each other, and a brush of gold."""
    a = Art(); [a.ell(R * .62 * math.cos(g), R * .52 * math.sin(g), R * .58, R * .50, c, .5) for g in np.linspace(-1.9, 3.13, 6)[:5]]
    return a.ell(0, R * .06, R * .50, R * .40, dark, .4).ell(0, 0, R * .32, R * .26, 'gold1', .5).ell(-R * .06, -R * .06, R * .12, R * .09, 'cream', 0)
def hydrangea(R, c, light, seed):
    """A ball of small four-petaled flowers."""
    r = random.Random(seed); a = Art().ell(0, 0, R, R * .82, c, .8)
    for i in range(11): g, q = i * 2.4, R * .80 * math.sqrt((i + .4) / 11); x, y = q * math.cos(g), q * .80 * math.sin(g); [a.ell(x + s * 2.3, y + t * 2, 2.5, 2.2, light if y < R * .15 else c, .22) for s, t in ((-1, 0), (1, 0), (0, -1), (0, 1))]; a.ell(x, y, .9, .9, 'cream', 0)
    return a
LEAVES = ('leaf', 'pine2', 'pine', 'pine')
part('hydrangea', shrub(4, 66, 50, LEAVES, 19, [(hydrangea(R, c, l, i), x, y) for i, (x, y, R, c, l) in enumerate(((-.62, .50, 13, 'sea3', 'foam2'), (.02, .86, 14, 'am2', 'am1'), (.60, .56, 13, 'sea3', 'foam2'), (-.24, .34, 12, 'am2', 'am1'), (.30, .28, 12, 'streak2', 'am1')))]), motion=[bend(.03, 3.6, 1.5)], gust=True)
part('camellia', shrub(6, 66, 50, LEAVES, 19, [(camellia(R, c, d), x, y) for x, y, R, c, d in ((-.66, .48, 11, 'red', 'red2'), (-.16, .88, 12, 'red', 'red2'), (.38, .74, 11, 'pinkf', 'pinkf2'), (.72, .32, 10, 'red', 'red2'), (-.28, .28, 10, 'pinkf', 'pinkf2'), (.18, .34, 11, 'red', 'red2'))]), motion=[bend(.03, 3.9, 1.5)], gust=True)
def laundry():
    a = Art(); a.stroke('M-120,0H120', 'straw', 5)
    for x, w, h, c in ((-86, 46, 58, 'white'), (-34, 34, 74, 'noren'), (14, 44, 52, 'red2'), (68, 52, 64, 'cream')): a.fill(f'M{x-w/2},-2H{x+w/2}L{x+w/2+3},{h}Q{x},{h+7} {x-w/2-2},{h-3}Z', c, .8)
    return a.fill('M-34,14l8,8l-8,8l-8,-8ZM-34,40l8,8l-8,8l-8,-8Z', 'white', 0).stroke('M48,20H90M48,34H90', 'teal', 4)
part('laundry_poles', Art().stroke('M-112,6V-150M112,6V-150', 'wood', 7).stroke('M-122,-154L-112,-142L-102,-154M102,-154L112,-142L122,-154', 'wood', 5)); part('laundry', laundry(), motion=[bend(.07, 2.9, 1.3, .3)], gust=True)
a = Art()
for x, s, c in ((-52, .9, 'red'), (0, 1.1, 'red'), (52, .9, 'red')): b = Art().fill('M-20,6V-30C-22,-52 22,-52 20,-30V6Z', 'stone').ell(0, -58, 17, 18, 'stone').fill('M-21,-40H21L17,-18Q0,-12 -17,-18Z', c, .8).fill('M-18,-64C-16,-82 16,-82 18,-64Z', c, .8).line('M-9,-58q3,3 6,0M3,-58q3,3 6,0M-4,-49q4,3 8,0', .7); a.add(b, x, 0, s)
part('jizo', a)
part('little_torii', Art().fill('M-52,-150H-42L-46,6H-60ZM42,-150H52L60,6H46Z', 'red').fill('M-70,-128H70V-117H-70Z', 'red').fill('M-84,-168C-40,-158 40,-158 84,-168L80,-146H-80Z', 'dark', .9).fill('M-62,-10H-42V6H-62ZM42,-10H62V6H42Z', 'dark', .6))
fox = Art().fill('M-24,6H28V-10H-24Z', 'stone2').fill('M20,-10C24,-34 12,-46 8,-62L14,-84L4,-78L-8,-84L-10,-66L-24,-58L-8,-52C-10,-36 -14,-24 -14,-10Z', 'white').fill('M18,-10C40,-22 46,-52 34,-74C32,-52 24,-44 18,-36Z', 'white', .9).fill('M-9,-50L10,-52L12,-42L-8,-40Z', 'red', .7).stroke('M-6,-66l5,-1', 'dark', 2.4)
part('fox', fox)
part('handcart', Art().fill('M-84,-52H60L52,-26H-70Z', 'wood').stroke('M52,-40L122,-20', 'wood', 7).ell(-10, -22, 28, 28, 'wood2').ell(-10, -22, 21, 21, 'cloud2', .6).stroke('M-10,-50V6M-38,-22H18M-30,-42L10,-2M-30,-2L10,-42', 'wood2', 4).ell(-10, -22, 6, 6, 'steel', .7).fill('M-70,-52C-74,-88 -30,-92 -26,-52ZM-30,-52C-32,-82 12,-84 14,-52Z', 'straw', .9).line('M-60,-60q14,6 28,0M-18,-60q12,6 24,0', .5))
part('crates', Art().fill('M-56,6V-42H-4V6ZM2,6V-36H52V6ZM-34,-42V-84H14V-42Z', 'cu1').line('M-56,-18H-4M-30,-42V6M2,-15H52M27,-36V6M-34,-63H14M-10,-84V-42', .6))
a = Art(); [a.fill(f'M{x-22},{y+6}C{x-27},{y-12} {x-27},{y-32} {x-22},{y-50}H{x+22}C{x+27},{y-32} {x+27},{y-12} {x+22},{y+6}Z', 'wood', .9).stroke(f'M{x-25},{y-36}H{x+25}M{x-25},{y-8}H{x+25}', 'steel', 4).ell(x, y - 50, 21, 5, 'cu1', .7) for x, y in ((-28, 0), (28, 0), (0, -52))]; part('barrels', a)
a = Art()
for r_ in range(3): [a.ell(-52 + 26 * i + 13 * (r_ % 2), -8 - 23 * r_, 13, 12, 'cu1', .8).ell(-52 + 26 * i + 13 * (r_ % 2), -8 - 23 * r_, 5, 5, 'cu2', 0) for i in range(5 - r_)]
part('woodpile', a)
part('notice_board', House(True).rect(-58, -128, -48, 6, 'wood').rect(48, -128, 58, 6, 'wood').rect(-54, -118, 54, -46, 'cu1').fill('M-74,-120L-54,-146H54L74,-120Z', 'tile', .9).fill('M-46,-112H-14V-66H-46ZM-6,-108L22,-112L26,-70L-2,-66ZM30,-108H48V-78H30Z', 'cream', .7).line('M-40,-102H-20M-40,-92H-20M-40,-82H-26M2,-98L18,-100M3,-88L19,-90', .6).ell(39, -92, 5, 5, 'red', 0))
part('stone_lamp', Art().fill('M-26,6V-6H26V6ZM-9,-6V-54H9V-6ZM-22,-54H22L18,-64H-18Z', 'stone').fill('M-16,-64V-88H16V-64Z', 'glow_paper').stroke('M-16,-64V-88M0,-64V-88M16,-64V-88', 'stone2', 5).fill('M-34,-86C-20,-92 -12,-102 -8,-110H8C12,-102 20,-92 34,-86Z', 'stone').ell(0, -114, 6, 7, 'stone', .8))
def sea_light():
    """The harbour's light: a tall stone lantern with a wooden room on top."""
    a = House(True, 79); a.fill('M-70,6L-46,-180H46L70,6Z', 'stone'); [a.line(f'M{-68+.13*k:.0f},{-k}H{68-.13*k:.0f}', .5) for k in range(18, 176, 26)]; [a.line(f'M{x},{-y}v-26', .5) for x, y in ((-30, 18), (14, 18), (-8, 44), (34, 44), (-26, 70), (10, 70), (-4, 96), (26, 96), (-20, 122), (12, 122))]
    a.rect(-58, -192, 58, -178, 'wood2'); a.rect(-36, -246, 36, -192, 'glow_core').stroke('M-36,-192V-246M-12,-192V-246M12,-192V-246M36,-192V-246M-36,-220H36', 'wood2', 5); a.roofed(0, -306, -240, 14, 70, 8); return a.ell(0, -312, 8, 10, 'gold', .8)
part('sea_light', sea_light(), weight=2.7)
def quay():
    """The low wall of the harbour, four tiles long."""
    r = random.Random(12); a = Art(); L = 4 * UNIT; a.fill(f'M-6,-60H{L+6}V20H-6Z', 'ter', .8)
    for y, h, a0, a1 in ((-42, 30, 40, 70), (-13, 32, 46, 80), (-64, 21, 92, 124)):
        x, W = -r.uniform(0, 30), []
        while x < L + (W[0][0] if W else 0) - a0: w = r.uniform(a0, a1); W.append((x, w)); x += w
        W[-1] = (W[-1][0], L + W[0][0] - W[-1][0])
        for u, w in W:
            state = r.getstate()
            for o in (0, L, -L):
                if -130 < u + o < L + 10: r.setstate(state); block(a, r, u + o + 2, u + o + w - 2, y, h, 'ter2' if h == 21 else None)
    for x, y in ((70, -40), (290, -12), (455, -41)): [a.ell(x + u, y, q, q * .55, 'leaf2' if u else 'leaf', .45) for u, q in ((-11, 7), (11, 7), (0, 10))]
    return a
part('quay', quay(), period=4 * UNIT); r = random.Random(4); part('quay_end', block(block(block(block(Art(), r, -34, 34, -13, 33), r, -30, 28, -42, 31), r, -32, 30, -68, 28), r, -38, 38, -84, 20, 'ter2')); part('moored_boat', Art().stroke('M-10,-20V-128', 'wood2', 6).fill('M-52,-122H34L30,-108H-50Z', 'cream', .8).line('M-34,-122V-108M-14,-122V-108M8,-122V-108', .6).fill('M-104,-34C-60,-18 50,-18 116,-46C108,-18 92,2 76,10H-72C-88,2 -100,-14 -104,-34Z', 'cu3').fill('M-98,-20C-60,-6 50,-6 106,-28C98,-10 88,4 76,10H-72C-84,4 -94,-8 -98,-20Z', 'cu2', 0).ell(40, -28, 15, 12, 'straw', .7), motion=[sway(1.6, 4.4), bob(0, .025, 3.7)]); part('bollard', Art().fill('M-14,6L-11,-44H11L14,6Z', 'wood2').fill('M-18,-52H18V-42H-18Z', 'wood').stroke('M-14,-20H14M-14,-13H14', 'straw', 5).stroke('M14,-16C40,10 52,-10 74,4', 'straw', 5))
def mound():
    """A green hill with stone steps. Twice this size on the street."""
    r = random.Random(3); a = Art(); t = np.linspace(-1, 1, 70); w, h = 360, 96; y = -h * np.clip(1 - np.abs(t) ** 3.4, 0, 1) * (1 + .03 * np.sin(9 * t)); a.poly([*zip(t * w, y), (w, 60), (-w, 60)], 'pine2')
    for i in range(46): u = r.uniform(-.92, .92); x, b = u * w, np.interp(u, t, y) + r.uniform(5, 74); a.fill(taper([(x + 13 * k, b - 5 * (1 - k * k)) for k in np.linspace(-1, 1, 9)], 2.6 * (1 - np.linspace(-1, 1, 9) ** 2) + .2), ('leaf2', 'pine')[i % 2], 0)
    for i in range(11): q = 13 + i * 1.8; a.fill(f'M{-40-q:.0f},{-h+9*i+9}V{-h+9*i}H{-40+q:.0f}V{-h+9*i+9}Z', ('stone', 'stonew')[i % 2], .5)
    return a
part('mound', mound(), weight=1.4)
SMALL = dict(PARTS)
PARTS.clear(); PARTS.update(KEPT[0]); PARTS.update(SMALL); PLACES.clear(); PLACES.update(KEPT[1])
