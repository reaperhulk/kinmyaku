"""Layer 3, Rose City: Jordan, Egypt and Morocco. Usage: rose_city.py OUTDIR [PART ...]"""
from parts import *
from cedar_roots import blob, path, far, rill, drop_base
from sea import claw
PARTS.clear(); PLACES.clear(); S = 'rose_city'
R4 = ('rose1', 'rose2', 'rose3', 'rose4')

# ---- Jordan: carved stone
def column(h, w=30, broken=False, tone=R4):
    a = Art(); a.fill(f'M{-w*.8},4H{w*.8}V-10H{-w*.8}Z', tone[1]).fill(f'M{-w*.66},-10H{w*.66}V-22H{-w*.66}Z', tone[0], .8); top = -h if not broken else -h * .62
    t = f'M{-w*.5},-22L{-w*.44},{top}' + (f'L{-w*.2},{top-14}L{w*.05},{top+6}L{w*.25},{top-9}L{w*.44},{top+10}' if broken else f'H{w*.44}') + f'L{w*.5},-22Z'; a.fill(t, tone[1]); a.fill(f'M{-w*.46},-23L{-w*.40},{top+3}H{-w*.18}L{-w*.2},-23Z', tone[0], 0).fill(f'M{w*.2},-23L{w*.18},{top+12}L{w*.42},{top+12}L{w*.47},-23Z', tone[2], 0); [a.line(f'M{w*k},-24L{w*k*.88},{top+16}', .5) for k in (-.18, .02, .2)]
    if not broken: a.fill(f'M{-w*.46},{top}C{-w*.5},{top-14} {-w*.9},{top-18} {-w*.86},{top-32}H{w*.86}C{w*.9},{top-18} {w*.5},{top-14} {w*.46},{top}Z', tone[0]).line(f'M{-w*.5},{top-6}C{-w*.3},{top-24} {-w*.1},{top-24} 0,{top-6}C{w*.1},{top-24} {w*.3},{top-24} {w*.5},{top-6}', .7).fill(f'M{-w*.95},{top-32}H{w*.95}V{top-42}H{-w*.95}Z', tone[1], .8)
    return a
part('column', column(210)); part('column_broken', column(210, broken=True)); part('column_drum', Art().add(drop_base(column(64, 34)), 0, 0))
def treasury():
    """The rock-cut front of the Treasury at Petra: two storeys, a round shrine between half gables, an urn on top."""
    a = Art(); a.fill('M-236,6V-330H-214V-560H214V-330H236V6Z', 'rose3'); a.fill('M-222,6H222V-14H-222ZM-206,-14H206V-26H-206Z', 'rose1', .8); a.fill('M-206,-26H206V-262H-206Z', 'rose4', .8)
    a.fill('M-44,-26V-196H44V-26Z', 'crust2').fill('M-56,-196H56V-210H-56Z', 'rose1', .8).fill('M-30,-26V-120C-30,-150 30,-150 30,-120V-26Z', 'glow_glass', .7).fill('M-16,-26V-112C-16,-130 16,-130 16,-112V-26Z', 'glow_core', 0)
    for s in (-1, 1): a.fill(f'M{s*84-22},-60h44v-96c0,-22 -44,-22 -44,0Z', 'rose3', .8).fill(f'M{s*84-13},-62C{s*84-15},-100 {s*84-9},-120 {s*84},-138C{s*84+9},-120 {s*84+15},-100 {s*84+13},-62Z', 'rose2', .7)
    [a.add(column(206, 34), x, -30) for x in (-184, -122, 122, 184)]; [a.add(column(206, 34), x, -30) for x in (-58, 58)]
    a.fill('M-226,-292H226V-274H-226Z', 'rose1').fill('M-226,-310H226V-292H-226Z', 'rose2'); [a.ell(x, -301, 5, 5, 'rose4', .5) for x in range(-210, 220, 30)]; a.fill('M-226,-310L0,-372L226,-310Z', 'rose2').fill('M-168,-316L0,-360L168,-316Z', 'rose3', .7).ell(0, -332, 12, 12, 'rose1', .7); a.fill('M-240,-318L0,-384L240,-318L236,-308L0,-372L-236,-308Z', 'rose1', .8)
    for s in (-1, 1):
        a.fill(f'M{s*206},-390V-532H{s*96}V-390Z', 'rose4', .8); [a.add(column(118, 24), s * x, -392) for x in (192, 112)]; a.fill(f'M{s*216},-556H{s*88}V-568H{s*216}Z', 'rose1', .8).fill(f'M{s*216},-568L{s*90},-612V-568Z', 'rose2').fill(f'M{s*222},-566L{s*86},-616V-604L{s*222},-554Z', 'rose1', .8); a.fill(f'M{s*152-11},-396C{s*152-13},-440 {s*152-7},-470 {s*152},-488C{s*152+7},-470 {s*152+13},-440 {s*152+11},-396Z', 'rose2', .7)
    a.fill('M-62,-390V-546H62V-390Z', 'rose3'); a.fill('M-16,-396C-20,-450 -10,-490 0,-512C10,-490 20,-450 16,-396Z', 'rose1', .8); [a.add(column(126, 22), x, -392) for x in (-50, 50)]; a.fill('M-76,-560H76V-546H-76Z', 'rose1').fill('M-78,-560C-60,-612 -26,-622 -14,-650H14C26,-622 60,-612 78,-560Z', 'rose2').line('M-40,-564C-30,-604 -14,-616 -6,-646M40,-564C30,-604 14,-616 6,-646M0,-562V-648', .6)
    return a.fill('M-15,-650H15L10,-660H-10Z', 'rose1', .8).fill('M-10,-660C-28,-676 -26,-704 -10,-712H10C26,-704 28,-676 10,-660Z', 'gold').fill('M-12,-712H12V-720H-12ZM-5,-720H5L0,-732Z', 'gold', .8)
part('treasury', treasury(), weight=2.2)
def camel():
    a = Art(); a.fill(taper(curve((-92, -112), (-112, -104), (-112, -80), (-104, -62)), np.linspace(7, 4, 24)), 'sand3', .8)
    for x, c in ((-62, 'sand3'), (44, 'sand3')): a.fill(f'M{x-12},-100L{x-6},-50L{x-9},0H{x+9}L{x+6},-50L{x+14},-100Z', c)
    a.fill('M-94,-104C-98,-142 -66,-150 -44,-150C-30,-196 8,-196 22,-150C46,-150 62,-142 72,-120C92,-116 96,-150 104,-176L128,-170C130,-130 112,-88 72,-88C40,-74 -60,-74 -80,-86C-90,-90 -94,-96 -94,-104Z', 'sand2').fill('M-80,-86C-60,-74 40,-74 72,-88C80,-88 90,-90 96,-96C60,-94 -40,-88 -90,-98Z', 'sand3', 0)
    for x in (-82, 60): a.fill(f'M{x-13},-98L{x-7},-48L{x-10},2H{x+10}L{x+7},-48L{x+15},-98Z', 'sand2')
    a.fill('M-50,-152C-30,-198 8,-198 28,-152L36,-108L-58,-108Z', 'red').fill('M-56,-122H33V-114H-58Z', 'gold', 0).fill('M-52,-140H30V-134H-53Z', 'teal', 0); [a.stroke(f'M{x},-108v13', 'gold', 4) for x in range(-52, 36, 12)]; return a
part('camel', camel(), (0, 0), motion=[squash(3.6, y=(.992, 1.012))])
part('camel_head', Art().fill('M-14,30C-20,4 -14,-30 6,-36C22,-40 40,-32 58,-22C68,-16 66,-4 54,-2C38,2 22,-2 14,10L12,32Z', 'sand2').fill('M-2,-34L-8,-52L8,-40Z', 'sand2', .8).ell(16, -22, 4, 4.4, 'dark', 0).stroke('M8,-30L24,-29', 'dark', 2.4).line('M36,-10Q50,-8 60,-12M57,-20l5,3', .7).fill('M-14,8L16,2L16,10L-13,18Z', 'red', .7).stroke('M28,-36L26,-2', 'red', 3), (0, 26), motion=[sway(4, 3.6)])
def lizard(): a = Art(); a.fill(taper(curve((-20, -10), (-50, -4), (-70, -20), (-96, -8)), np.linspace(14, 2, 24)), 'teal'); [a.stroke(d, 'teal2', 5) for d in ('M-14,-8L-22,2L-30,2', 'M16,-8L22,2L14,2')]; return a.fill('M-24,-12C-14,-24 14,-24 26,-18C40,-28 58,-22 60,-14C56,-6 38,-4 26,-6C12,0 -14,0 -24,-4Z', 'teal').ell(46, -18, 3, 3, 'gold', .6).stroke('M-12,-17l6,4M0,-19l6,4M12,-18l6,4', 'sea3', 3)
part('lizard', lizard(), (0, 0), motion=[squash(2.1, y=(.95, 1.04))])

# ---- Egypt: tombs
def cat_statue():
    """Bastet as a sitting cat with a gold collar and one earring."""
    a = Art(); a.fill('M-46,6H50V-10H-46Z', 'gold').fill('M36,-12C58,-18 60,-44 44,-52C50,-38 44,-26 24,-22Z', 'crust2', .8).fill('M-30,-10C-34,-50 -26,-104 -16,-122H14C24,-96 40,-60 38,-10Z', 'hair').fill('M-24,-12C-28,-50 -22,-96 -13,-116H-5C-12,-90 -14,-50 -12,-12Z', 'steel', 0)
    a.fill('M-15,-118L-13,-142H12L14,-118Z', 'hair', 0).fill('M-26,-160L-30,-192L-10,-176H8L28,-192L24,-160C22,-138 10,-128 -1,-128C-12,-128 -24,-138 -26,-160Z', 'hair'); [a.fill(f'M{x-8},-156q8,-8 16,0q-8,6 -16,0Z', 'glow_teal', .5).ell(x, -156, 1.8, 3.4, 'dark', 0) for x in (-12, 11)]; a.stroke('M-1,-146v5M-7,-138q6,4 12,0', 'gold', 2); a.fill(taper(curve((-22, -120), (-14, -100), (12, -100), (20, -120)), [14] * 24), 'gold').fill(taper(curve((-20, -117), (-13, -101), (11, -101), (18, -117)), [5] * 24), 'teal', 0)
    return a.stroke('M26,-178a6,6 0 1,0 5,-4', 'gold', 3)
part('cat_statue', cat_statue())
def mummy_case():
    a = Art(); s = 'M0,-250C26,-250 34,-226 34,-204C60,-196 66,-170 60,-130L36,4H-36L-60,-130C-66,-170 -60,-196 -34,-204C-34,-226 -26,-250 0,-250Z'; a.fill(s, 'gold'); a.fill('M0,-250C26,-250 34,-226 34,-204L40,-160H18V-200C18,-226 -18,-226 -18,-200V-160H-40L-34,-204C-34,-226 -26,-250 0,-250Z', 'teal2', .8); [a.stroke(f'M{-34+k},{y}L{-20},{y}M{20},{y}L{34-k},{y}', 'gold', 4) for y, k in ((-214, 3), (-200, 0), (-186, -2), (-172, -3))]
    a.ell(-7, -208, 4, 2.6, 'dark', 0).ell(7, -208, 4, 2.6, 'dark', 0).stroke('M-6,-190q6,4 12,0', 'dark', 2).fill('M-4,-184H4L3,-160H-3Z', 'teal2', .5); a.stroke('M-40,-142L16,-112M40,-142L-16,-112', 'red', 7).stroke('M16,-112V-160q0,-10 -9,-9M-16,-112L-24,-164', 'teal2', 4)
    [a.fill(f'M{-54+i*5.4},{-92+i*24}H{54-i*5.4}L{52-i*5.4},{-82+i*24}H{-52+i*5.4}Z', ('teal', 'red', 'teal2', 'cream')[i % 4], .6) for i in range(4)]; return a
part('mummy_case', mummy_case())
for i, k in enumerate(('man', 'jackal', 'falcon')):
    a = Art().fill('M-26,4C-34,-30 -34,-52 -24,-66H24C34,-52 34,-30 26,4Z', 'cream').fill('M8,4C16,-24 16,-50 10,-66H24C34,-52 34,-30 26,4Z', 'cream2', 0).stroke('M-12,-48V-12M0,-48V-12M12,-48V-12', 'teal2', 2.4)
    a.fill({'man': 'M-24,-66C-26,-96 -14,-106 0,-106C14,-106 26,-96 24,-66Z', 'jackal': 'M-20,-66L-22,-88L-20,-120L-8,-98H6L18,-120L22,-92L44,-82L42,-74L18,-72L16,-66Z', 'falcon': 'M-22,-66C-26,-96 -12,-108 4,-106C18,-104 24,-94 22,-86C28,-84 28,-76 22,-74L18,-66Z'}[k], ('teal', 'hair', 'gold')[i]).ell(6, -88, 3, 3, 'white' if k == 'jackal' else 'dark', 0); part(f'tomb_jar_{i+1}', a)
part('scarab', Art().stroke('M-18,-8L-32,-2M-12,-4L-22,6M18,-8L32,-2M12,-4L22,6M-20,-18L-32,-22M20,-18L32,-22', 'dark', 4).ell(0, -14, 24, 18, 'teal').line('M0,-30V3M-22,-18Q0,-26 22,-18', .8).ell(-8, -10, 4, 6, 'sea3', 0).ell(0, -32, 11, 8, 'teal2'), (0, 0), motion=[bob(.5, .008, .5, 8.4), sway(3, .5)])
def tomb_picture():
    """A painted panel: a boy holding up a lotus to a cat. The oval ring spells FINN: a viper, a reed, and two ripples."""
    a = Art(); a.fill('M-170,6L-166,-226L168,-222L172,4Z', 'sand1').fill('M-154,-10H156V-22H-154Z', 'teal2', .5); [a.fill(f'M{x},-206h12v10h-12Z', ('red', 'teal', 'gold')[(x // 14) % 3], .5) for x in range(-154, 150, 14)]
    a.fill('M-34,-22L-44,-60L-36,-62L-22,-34L-20,-22ZM-10,-22L-2,-62L8,-60L4,-22Z', 'cu2', .7).fill('M-42,-58L-32,-96H-4L10,-58Z', 'white', .8).line('M-20,-94L-22,-60M-12,-94L-8,-60', .5).fill('M-34,-94C-40,-126 -28,-132 -18,-132C-6,-132 2,-124 -2,-94Z', 'cu2', .8).fill(taper([(-6, -122), (16, -112), (34, -134)], [9, 8, 7]), 'cu2', .7).fill(taper([(-30, -122), (-46, -104), (-38, -86)], [9, 8, 7]), 'cu2', .7)
    a.fill('M-34,-150C-34,-172 -4,-174 -2,-152C-2,-138 -12,-132 -18,-132C-28,-132 -34,-138 -34,-150Z', 'cu2', .8).fill('M-36,-146C-40,-174 -4,-180 0,-158C-10,-162 -20,-162 -24,-146Z', 'hair', .6).fill('M-34,-150C-46,-148 -46,-134 -40,-128C-40,-138 -36,-142 -31,-143Z', 'hair', .5).ell(-9, -151, 3, 2.4, 'dark', 0).stroke('M34,-134V-150', 'leaf', 3).fill('M34,-148C22,-156 20,-166 22,-172L30,-164L34,-178L38,-164L46,-172C48,-166 46,-156 34,-148Z', 'teal', .6)
    a.fill('M62,-22C56,-52 66,-74 78,-82H92C104,-64 106,-40 104,-22Z', 'cream', .8).fill('M66,-86L64,-108L74,-98H86L96,-108L94,-86C90,-76 72,-76 66,-86Z', 'seal', .8).ell(75, -90, 2.4, 2.4, 'glow_eye', 0).ell(86, -90, 2.4, 2.4, 'glow_eye', 0).fill(taper(curve((102, -28), (122, -30), (124, -60), (114, -72)), np.linspace(8, 5, 24)), 'seal', .7)
    a.fill('M-136,-48V-160C-136,-184 -92,-184 -92,-160V-48C-92,-34 -136,-34 -136,-48Z', 'white', .9).fill('M-138,-36H-90V-28H-138Z', 'gold', .6)
    a.stroke('M-130,-146C-124,-154 -116,-138 -110,-146C-106,-150 -100,-148 -98,-144M-130,-146l-3,-7M-130,-146l4,-7', 'dark', 3.4)      # f
    a.fill('M-116,-134C-108,-126 -108,-110 -113,-104H-118C-120,-114 -120,-126 -116,-134Z', 'leaf', .5).stroke('M-116,-104V-96', 'dark', 2.6)      # i
    [a.stroke(f'M-131,{y}l5,-7l5,7l5,-7l5,7l5,-7l5,7l5,-7', 'teal2', 3.2) for y in (-74, -56)]; return a.fill('M132,-222L168,-222L171,-150L158,-168L150,-190L138,-200ZM-168,-60L-150,-40L-158,-10L-170,6Z', 'sand3', .8)      # n n, then plaster that has fallen away
part('tomb_picture', tomb_picture())
def sphinx():
    a = Art(); a.fill('M-150,6V-14H156V6Z', 'sand3').fill('M-146,-14C-152,-50 -132,-76 -96,-78C-50,-82 0,-88 34,-84L60,-40L132,-36C146,-34 146,-16 138,-14Z', 'sand2').fill('M-110,-14C-118,-48 -84,-58 -66,-40C-58,-30 -60,-20 -62,-14Z', 'sand1', .8).fill('M60,-14V-34L132,-32C142,-30 142,-18 136,-14Z', 'sand1', .8).fill('M20,-60C10,-100 20,-150 52,-158C86,-150 96,-110 92,-66L72,-52H36Z', 'gold')
    [a.stroke(d, 'teal2', 5) for d in ('M24,-120L38,-116M22,-100L36,-98M22,-82L38,-82M80,-116L92,-120M82,-98L94,-100M80,-82L93,-82')]if False else a.stroke('M25,-122L38,-117M22,-104L36,-100M22,-84L38,-82M78,-117L90,-122M80,-100L94,-104M78,-82L92,-84', 'teal2', 5); return a.fill('M38,-128C38,-140 78,-140 78,-128V-104C78,-90 66,-82 58,-82C50,-82 38,-90 38,-104Z', 'sand1', .9).ell(49, -114, 3.6, 2.6, 'dark', 0).ell(67, -114, 3.6, 2.6, 'dark', 0).stroke('M52,-96q6,3 12,0', 'dark', 2.4).fill('M54,-82H62L61,-64H55Z', 'teal2', .6).line('M-120,-62q20,10 40,0M-10,-70q14,30 6,54', .6)
part('sphinx', sphinx()); part('obelisk', Art().fill('M-34,6H34V-10H-34Z', 'rose3').fill('M-24,-10L-17,-250L0,-276L17,-250L24,-10Z', 'rose2').fill('M6,-10L4,-268L17,-250L24,-10Z', 'rose3', 0).fill('M-17,-250L0,-276L17,-250Z', 'gold').stroke('M-8,-226h12M-8,-214l12,4M-6,-196a5,5 0 1,0 8,0M-10,-176h14v10h-14M-6,-150v18M2,-150v18M-10,-116q8,-8 16,0M-10,-96h16M-10,-86h16M-4,-70l8,14h-14Z', 'rose4', 3))
part('torch', Art().fill('M-12,-34H12L5,20H-5Z', 'brass').fill('M-16,-42H16V-32H-16Z', 'brass2', .8)); part('flame', Art().fill('M0,4C-20,-2 -18,-24 -8,-36C-8,-28 -4,-26 -2,-28C-6,-42 2,-54 6,-62C6,-48 20,-36 18,-16C16,-2 8,4 0,4Z', 'glow_lava', .7).fill('M0,2C-10,-2 -10,-14 -2,-24C0,-16 4,-20 5,-30C12,-20 12,-2 0,2Z', 'glow_hot', 0), motion=[bend(.05, .62, 1.6, .5), squash(.47, y=(.9, 1.12))], gust=True)

# ---- Morocco: lamps, cloth, tiles
def star_lamp(k):
    a = Art(); a.stroke('M0,-8V46', 'brass2', 4); y = 46
    if k == 0: a.fill(f'M-9,{y}H9L30,{y+26}L38,{y+66}L20,{y+104}L0,{y+124}L-20,{y+104}L-38,{y+66}L-30,{y+26}Z', 'brass'); P = [(0, y + 30, 'glow_glass'), (-21, y + 58, 'glow_rose'), (21, y + 58, 'glow_rose'), (0, y + 62, 'glow_core'), (-12, y + 92, 'glow_teal'), (12, y + 92, 'glow_teal')]
    elif k == 1: a.fill(f'M-8,{y}H8C14,{y+18} 44,{y+26} 44,{y+58}C44,{y+92} 14,{y+100} 0,{y+116}C-14,{y+100} -44,{y+92} -44,{y+58}C-44,{y+26} -14,{y+18} -8,{y}Z', 'brass'); P = [(x, y + 58 + 18 * (abs(x) < 9) * s, 'glow_glass' if x else 'glow_core') for x, s in ((-28, 0), (28, 0), (0, -1), (0, 1))] + [(-14, y + 58, 'glow_blue'), (14, y + 58, 'glow_blue')]
    else: a.fill(f'M-20,{y+4}H20L28,{y+20}H-28Z', 'brass1').fill(f'M-26,{y+20}H26V{y+88}H-26Z', 'brass').fill(f'M-30,{y+88}H30L16,{y+104}H-16Z', 'brass1'); P = []; a.fill(f'M-17,{y+84}V{y+46}C-17,{y+22} 17,{y+22} 17,{y+46}V{y+84}Z', 'glow_glass', .8).ell(0, y + 60, 6, 13, 'glow_core', 0).stroke(f'M-17,{y+56}H17M0,{y+28}V{y+84}', 'brass2', 2.4)
    for x, v, c in P: r = 11 if c != 'glow_core' else 13; a.poly([(x + r * (1 if i % 2 == 0 else .55) * math.cos(i * math.pi / 8), v + r * (1 if i % 2 == 0 else .55) * math.sin(i * math.pi / 8)) for i in range(16)], c, .5)
    return a.stroke(f'M0,{y+(124, 116, 104)[k]}v14', 'red', 5)
for i in range(3): part(f'brass_lamp_{i+1}', star_lamp(i), motion=[sway(3 + .5 * i, 3.6 + .5 * i)], gust=True)
def arch():
    a = Art(); a.fill('M-150,6V-300H150V6H78V-128C104,-164 92,-232 0,-246C-92,-232 -104,-164 -78,-128V6Z', 'cream').fill('M-78,6V-128C-104,-164 -92,-232 0,-246C92,-232 104,-164 78,-128V6H62V-130C84,-164 74,-216 0,-228C-74,-216 -84,-164 -62,-130V6Z', 'teal', .9)
    for i in range(13): t = math.pi * (1 + i / 12); x, y = 88 * math.cos(t) * .92, -164 + 74 * math.sin(t); a.add(Art().poly([(7 * (1 if j % 2 == 0 else .5) * math.cos(j * math.pi / 8), 7 * (1 if j % 2 == 0 else .5) * math.sin(j * math.pi / 8)) for j in range(16)], 'gold', .5), x, y)
    a.fill('M-150,-300H150V-280H-150Z', 'teal2', .9).fill('M-160,-312H160V-298H-160Z', 'rose2', .9); [a.poly([(x, -299), (x + 9, -290), (x, -281), (x - 9, -290)], 'gold', .4) for x in range(-135, 150, 27)]
    for s in (-1, 1): [a.fill(f'M{s*114-26},{y}h52v44h-52Z', c, .6).poly([(s * 114 + 17 * (1 if j % 2 == 0 else .55) * math.cos(j * math.pi / 8), y + 22 + 17 * (1 if j % 2 == 0 else .55) * math.sin(j * math.pi / 8)) for j in range(16)], d, .5) for y, c, d in ((-46, 'teal', 'cream'), (-92, 'teal2', 'gold'), (-138, 'teal', 'cream'))]
    return a
part('tile_arch', arch())
def rug():
    a = Art().fill('M-54,-4H54V170H-54Z', 'red'); a.fill('M-46,4H46V162H-46Z', 'teal2', .6).fill('M-39,11H39V155H-39Z', 'red', .6)
    for y, c, d in ((38, 'gold', 'teal'), (83, 'cream', 'red2'), (128, 'gold', 'teal')): a.poly([(0, y - 21), (30, y), (0, y + 21), (-30, y)], c, .6).poly([(0, y - 12), (17, y), (0, y + 12), (-17, y)], d, .5)
    [a.stroke(f'M{x},170v13', 'cream', 3) for x in range(-50, 54, 10)]; return a
part('rug', rug(), motion=[bend(.045, 4.2, 1.5, .25)], gust=True)
def awning(): a = Art(); xs = np.linspace(-140, 140, 9); [a.fill(f'M{xs[i]},{-6}L{xs[i]*1.02},{40+18*(1-(xs[i]/140)**2):.0f}Q{(xs[i]+xs[i+1])/2:.0f},{66+18*(1-(xs[i]/140)**2):.0f} {xs[i+1]*1.02},{40+18*(1-(xs[i+1]/140)**2):.0f}L{xs[i+1]},-6Z', ('red', 'cream')[i % 2], .8) for i in range(8)]; return a
part('awning', awning(), motion=[bend(.05, 3.1, 1.3, .2), squash(3.7, y=(.97, 1.03))], gust=True)
part('teapot', Art().fill('M-30,2C-42,-24 -26,-46 0,-48C26,-46 42,-24 30,2Z', 'brass').fill('M8,2C18,-18 16,-40 6,-48C28,-44 42,-24 30,2Z', 'brass2', 0).fill('M28,-22C44,-24 44,-44 60,-50L58,-40C52,-34 50,-14 30,-10Z', 'brass').stroke('M-32,-32C-60,-36 -56,-2 -34,-8', 'brass2', 6).fill('M-14,-46C-12,-60 12,-60 14,-46Z', 'brass1', .8).ell(0, -61, 4, 5, 'red', .7).fill('M70,2L66,-24H90L86,2Z', 'glow_teal', .8).fill('M69,-12H87L86,2H70Z', 'leaf2', 0)); part('tagine', Art().fill('M-44,-14H44L34,4H-34Z', 'boot').fill('M-38,-14C-22,-30 -12,-50 -7,-72H7C12,-50 22,-30 38,-14Z', 'cu2').ell(0, -76, 9, 7, 'cu2').stroke('M-24,-24q6,7 12,0q6,7 12,0q6,7 12,0q6,7 12,0', 'cream', 3))
def frond(L, seed):
    r = random.Random(seed); a = Art(); c = curve((0, 0), (L * .35, -L * .32), (L * .8, -L * .22), (L, L * .22), n=30); d = np.gradient(c, axis=0); d /= np.hypot(*d.T)[:, None]; N = np.stack([-d[:, 1], d[:, 0]], 1)
    for s, col in ((1, 'palm3'), (-1, 'palm')):
        p = [c[2]]
        for i in range(3, 30, 2): w = L * .30 * math.sin(math.pi * min(i / 31, 1)) ** .7; p += [c[i] + N[i] * s * w * .35, c[i] + N[i] * s * w + d[i] * w * .5]
        a.poly([*p, c[-1], *c[::-1]], col, .7)
    return a.fill(taper(c, np.linspace(7, 1.5, 30)), 'palm2', .5)
def trunk(): a = Art(); c = curve((0, 6), (-14, -80), (22, -160), (30, -236), n=30); a.fill(taper(c, np.linspace(26, 15, 30)), 'sand3'); [a.line(f'M{c[i][0]-11+i*.12:.0f},{c[i][1]:.0f}q11,8 {22-i*.24:.0f},0', .6) for i in range(2, 29, 2)]; return a
part('palm_trunk', trunk(), motion=[bend(.05, 5.8, 1.8)], gust=True); part('palm_frond_1', frond(130, 1), motion=[sway(3.4, 3.3)], gust=True); part('palm_frond_2', frond(100, 2), motion=[sway(4.2, 2.9)], gust=True); part('dates', Art().stroke('M0,-6V16', 'palm2', 4).add(Art().ell(-8, 20, 6, 8, 'cu3').ell(8, 21, 6, 8, 'cu3').ell(0, 27, 6, 8, 'cu2').ell(-5, 36, 6, 8, 'cu3').ell(6, 38, 6, 8, 'cu2')), motion=[sway(3, 2.6)], gust=True)
part('palm_frond_up', Art().add(frond(112, 3), rot=-48), motion=[sway(3.0, 3.7)], gust=True); part('palm_frond_down', Art().add(frond(118, 4), rot=34), motion=[sway(3.8, 3.0)], gust=True)
def put_palm(x, y, s, tag):
    place(S, 'palm_trunk', x, y, scale=s, tag=tag); u = s / UNIT
    for n, fl, q in (('up', False, .9), ('up', True, .9), ('down', False, .95), ('down', True, .95), (2, False, 1.1), (2, True, 1.1), (1, False, 1), (1, True, 1)): place(S, f'palm_frond_{n}', x + 30 * u, y - 238 * u, scale=s * q, flip=fl, parent=tag)
    place(S, 'dates', x + 24 * u, y - 226 * u, scale=s, parent=tag)
def fennec():
    a = Art(); a.fill('M-34,-10C-66,-8 -80,-30 -72,-44C-60,-34 -46,-34 -28,-34Z', 'sand1').fill('M-72,-44C-78,-36 -78,-24 -70,-18C-66,-26 -64,-34 -64,-38Z', 'hair', 0).fill('M-36,2C-44,-34 -10,-46 14,-40C28,-34 28,-10 22,2Z', 'sand1').fill('M-26,2C-30,-14 -16,-20 -8,-10L-4,2Z', 'sand2', .7); return a.fill('M0,-36C8,-28 22,-28 26,-36C32,-26 30,-12 26,2H18L17,-12L14,2H5C4,-12 0,-24 0,-36Z', 'cream', .7)
part('fennec', fennec(), motion=[squash(2.4, y=(.985, 1.02))]); part('fennec_head', Art().fill('M-16,-8L-40,-52L0,-28ZM18,-8L42,-52L6,-28Z', 'sand1').fill('M-18,-16L-34,-44L-6,-28ZM20,-16L36,-44L10,-28Z', 'blush', 0).fill('M-24,-14C-22,-34 26,-34 28,-14C24,4 8,12 2,14C-6,12 -20,4 -24,-14Z', 'sand1').fill('M-22,-8C-12,-4 -6,2 2,14C10,2 16,-4 26,-8C22,4 8,12 2,14C-4,12 -18,4 -22,-8Z', 'cream', 0).ell(-10, -11, 3.6, 4.4, 'dark', 0).ell(14, -11, 3.6, 4.4, 'dark', 0).ell(2, 10, 3.6, 3, 'dark', 0), (0, 10), motion=[sway(5, 3.1)])
part('grapple', Art().stroke('M0,10V74', 'sand3', 6).ell(0, 4, 10, 10, 'steel').fill('M-6,-6H6V-30H-6Z', 'steel', .8).fill('M0,-26C-14,-30 -34,-26 -40,-52L-28,-46C-22,-36 -10,-38 0,-40C10,-38 22,-36 28,-46L40,-52C34,-26 14,-30 0,-26Z', 'steel').fill('M-5,-34L0,-62L5,-34Z', 'steel', .8), motion=[bob(0, .03, 2.1)]); part('grapple_ring', Art().fill('M-16,-12H16V4H-16Z', 'brass2').fill('M0,2A24,24 0 1,1 -.1,2ZM0,11A15,15 0 1,0 .1,11Z', 'brass'), motion=[sway(4, 2.8)], gust=True)

# ---- sand
part('sand_fall', Art().fill('M-22,-10C-16,80 -28,200 -26,564H28C32,200 20,80 22,-10Z', 'sand1'), motion=[dict(type='flow', bands=5, speed=0, wobble=.2, waves=3, run=2.0, rough=.22, colors=['a27a54', 'd4ac70', 'f0d8a0'])], extra=rill)
for i, (w, h) in enumerate(((90, 44), (150, 62))): t = np.linspace(-1, 1, 40); part(f'sand_pile_{i+1}', Art().poly([*zip(t * w, -h * (1 - np.abs(t) ** 1.25)), (w, 8), (-w, 8)], 'sand1').poly([*zip(t[20:] * w, -h * (1 - np.abs(t[20:]) ** 1.25)), (w, 8), (w * .3, 8), (-w * .05, -h * .5)], 'sand2', 0).line(f'M{-w*.6},{-h*.16}q{w*.3},-9 {w*.55},2M{-w*.1},{-h*.42}q{w*.2},-7 {w*.36},4', .6))
def far_dunes():
    a = Art(); L = 12 * UNIT; xs = np.linspace(-60, L + 60, 220); u = xs / L * 6.2832
    for x, w, h in ((420, 250, 300), (760, 170, 210), (1240, 300, 350)): a.poly([(x - w, 0), (x, -h), (x + w, 0)], 'farrose3', .8).poly([(x + w * .18, 0), (x, -h), (x + w, 0)], 'farrose1', 0); [a.line(f'M{x-w*(1-k)},{-h*k}H{x+w*.18*(1-k)}', .4) for k in (.2, .4, .6, .8)]
    for y, h, k, c in ((-70, 34, 2, 'farrose4'), (-26, 26, 3, 'farrose2')): a.poly([*zip(xs, y - h * np.sin(u * k + y) - h * .4 * np.sin(u * (k + 2) + 1)), (xs[-1], 80), (xs[0], 80)], c)
    return a
part('far_pyramids', far_dunes(), period=12 * UNIT, weight=1.8); part('far_rose_1', far(23, 'farrose1', 'farrose2', 4), period=12 * UNIT, weight=2.); part('far_rose_2', far(29, 'farrose3', 'farrose4', 5), period=12 * UNIT, weight=1.6)

# ---- an example room on the test map
def P(n, x, y, **k): place(S, n, x, y, **k)
P('far_pyramids', 0, 6.3, depth=.35, repeat=True); P('far_pyramids', 0, 10.6, depth=.35, repeat=True)
for n, x, y, k in (('far_rose_2', 0, 1.3, .55), ('far_rose_1', 0, 1.5, .72), ('far_rose_2', 0, 7.7, .55), ('far_rose_1', 0, 7.9, .72)): P(n, x, y, depth=k, repeat=True)
P('treasury', 7.0, 7.02, scale=.56); P('column', 5.2, 7.0, scale=.9); P('sand_pile_1', 5.6, 7.02); P('brass_lamp_1', 9.0, 3.96, scale=.95); P('brass_lamp_3', 11.6, 3.96, scale=.8); P('brass_lamp_2', 12.6, 3.96, scale=.8); P('rug', 13.5, 5.0, scale=.6)
P('camel', 12.45, 7.0, scale=.72, tag='camel'); P('camel_head', 12.45 + .59, 7.0 - .83, scale=.72, parent='camel')
P('tomb_picture', 18.55, 9.7, scale=.82); P('brass_lamp_1', 17.4, 6.96, scale=.9); P('brass_lamp_2', 21.0, 6.96, scale=.9); P('sand_fall', 20.35, 6.9); P('sand_pile_2', 20.4, 11.02, scale=.8); P('cat_statue', 16.75, 11.0, scale=.85); P('mummy_case', 15.7, 11.0, scale=.85); [P(f'tomb_jar_{i+1}', 17.55 + .5 * i, 11.0, scale=.75) for i in range(3)]; P('scarab', 19.4, 11.0, scale=.7); P('fennec', 14.6, 11.0, scale=.9, tag='fen'); P('fennec_head', 14.6 + .11, 11 - .33, scale=.9, parent='fen'); P('grapple_ring', 19.3, 6.98)
# things that the room has no space for
S = 'rose_city_more'; put_palm(2, 7, 1., 'palm'); put_palm(4, 7, .75, 'palm_small'); P('tile_arch', 7, 7); P('awning', 10, 5); P('teapot', 9.6, 7); P('tagine', 10.6, 7); P('sphinx', 12.6, 7); P('obelisk', 14.4, 7); P('torch', 15.5, 5.5, tag='torch'); P('flame', 15.5, 5.5 - 40 / UNIT, parent='torch'); P('lizard', 16.6, 7); P('grapple', 17.8, 6.4)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
