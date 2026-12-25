"""Finn's nursery, hidden in Cedar Roots: a room 7 tiles wide and 4 high. Usage: nursery.py OUTDIR [PART ...]

The room only. Finn and the big brown bear are drawn with the other characters. The middle of the floor is left
clear for them. nursery_door_closed is set in the rock at the side, and changes to nursery_door_open."""
from parts import *
from cedar_roots import path, arc
import village_repairs as R
PARTS.clear(); PLACES.clear(); S = 'nursery'
def crane(c, c2): return Art().fill('M-6,6L-58,-6L-22,14Z', c2, .8).fill('M-10,12L-34,-52L16,2Z', c2, .8).fill('M-22,14L6,-6L28,8L4,26Z', c).fill('M6,8L34,-60L24,8Z', c, .9).fill('M22,8L62,-22L74,-14L60,-14L30,18Z', c, .8)
def letter(ch, c, size): return R.House(True).letters(ch, 0, 0, size, c, 'dela')
def star(n, r0, r1): return 'M' + 'L'.join(f'{(r0 if k % 2 == 0 else r1)*math.sin(math.pi*k/n):.1f},{-(r0 if k % 2 == 0 else r1)*math.cos(math.pi*k/n):.1f}' for k in range(2 * n)) + 'Z'
def shape(k, c):
    a = Art()
    if k == 'star': a.fill(star(5, 22, 10), c, 0)
    if k == 'moon': a.fill('M6,-22C-22,-18 -22,18 6,22C-6,10 -6,-10 6,-22Z', c, 0)
    if k == 'heart': a.fill('M0,18C-30,-4 -18,-24 0,-10C18,-24 30,-4 0,18Z', c, 0)
    if k == 'tri': a.fill('M0,-20L20,16L-20,16Z', c, 0)
    if k == 'sq': a.fill('M-16,-15L15,-17L17,16L-15,15Z', c, 0)
    if k == 'dot': a.ell(0, 0, 15, 15, c, 0)
    if k == 'ring': a.fill('M-19,0a19,19 0 1,0 38,0a19,19 0 1,0 -38,0ZM-9,0a9,9 0 1,1 18,0a9,9 0 1,1 -18,0Z', c, 0)
    if k == 'wave': a.stroke('M-24,4q8,-14 16,0t16,0t16,0', c, 7)
    if k == 'fish': a.fill('M-22,0C-12,-14 6,-12 12,-2L24,-12V12L12,2C6,12 -12,14 -22,0Z', c, 0).ell(-11, -3, 2.4, 2.4, 'nurs1', 0)
    if k == 'leaf': a.fill('M-16,16C-18,-8 0,-20 18,-18C18,2 4,18 -16,16Z', c, 0).stroke('M-20,20L8,-8', 'nurs1', 2.4)
    if k == 'sun': a.fill(star(9, 24, 15), c, 0)
    return a
KEEP = [(7.25, 3.25), (7.25, 3.55), (8.2, 4.95), (8.55, 4.95), (6.95, 2.6), (7.45, 2.65), (7.95, 2.75)] + [(9.1 + .3 * i, 2.45) for i in range(11)] + [(11.6, 2.8)]      # where other things hang
def wall():
    """Pale green plaster on the rock, with letters and shapes painted freely all over it by hand."""
    r = random.Random(8); w, h = 3.47 * UNIT, 3.98 * UNIT; top = [(x, -h + 9 * math.sin(x / 47) + r.uniform(-4, 4) + 26 * max(0, abs(x) / w - .9) * 10 * .5) for x in np.linspace(-w, w, 40)]; side = lambda s: [(s * (w + 6 * math.sin(y / 38 + s) + r.uniform(-3, 3)), y) for y in np.linspace(-h + 24, 4, 16)]
    a = Art().poly(side(-1)[::-1] + top[1:-1] + side(1), 'nurs')
    a.poly([(-w * .9, -h * .92), (-w * .2, -h * .95), (w * .5, -h * .9), (w * .55, -h * .7), (w * .1, -h * .62), (-w * .5, -h * .66), (-w * .88, -h * .74)], 'nurs1', 0); a.fill(f'M{-w+4},4V-34H{w-4}V4Z', 'pine_w', .9).fill(f'M{-w+4},-34H{w-4}V-26H{-w+4}Z', 'pine_w1', 0); [a.line(f'M{x},-26V4', .4) for x in range(int(-w) + 90, int(w), 130)]
    cs = ('red', 'teal', 'gold', 'streak', 'orange', 'pinkf2', 'sea2', 'leaf'); pts = [((x - 9.5) * UNIT, (y - 5.98) * UNIT) for x, y in KEEP]; items = list('FINNABCDEGHKLMOPRSTUWYZ'); r.shuffle(items); more = ['star', 'moon', 'heart', 'tri', 'sq', 'dot', 'ring', 'wave', 'fish', 'leaf', 'sun', 'star', 'heart', 'dot', 'tri', 'wave']; r.shuffle(more); items += more
    for i, k in enumerate(items):
        for _ in range(900):
            x, y = r.uniform(-w + 42, w - 42), r.uniform(-h + 46, -78); near_ = min([math.hypot(x - u, y - v) for u, v in pts] or [999])
            if near_ > 69: break
        else: continue
        pts.append((x, y)); c = cs[(i * 3 + i // 8) % 8]; a.add(letter(k, c, r.uniform(50, 66)) if len(k) == 1 else shape(k, c), x, y, 1 if len(k) == 1 else r.uniform(.9, 1.2), False, r.uniform(-20, 20))
    return a
part('nursery_wall', wall(), weight=2.2)
part('handprints', Art().add(*(lambda h: (h,))(Art().ell(0, 0, 14, 13, 'red', 0).fill('M-13,-4C-20,-18 -16,-26 -11,-24L-5,-8ZM-6,-9C-8,-28 -3,-33 0,-30L2,-10ZM3,-10C6,-29 11,-30 12,-25L10,-7ZM10,-6C17,-20 22,-20 22,-15L15,1ZM-12,6C-26,2 -27,-4 -23,-6L-10,-2Z', 'red', 0)), -20, 0, 1, False, -12).add(Art().ell(0, 0, 14, 13, 'sea2', 0).fill('M-13,-4C-20,-18 -16,-26 -11,-24L-5,-8ZM-6,-9C-8,-28 -3,-33 0,-30L2,-10ZM3,-10C6,-29 11,-30 12,-25L10,-7ZM10,-6C17,-20 22,-20 22,-15L15,1ZM-12,6C-26,2 -27,-4 -23,-6L-10,-2Z', 'sea2', 0), 30, 6, 1, True, 10))
def bed():
    """A low bed frame with slatted ends, near the floor so that he can climb in by himself."""
    a = Art(); W = 148
    for x in (-W, W): a.fill(f'M{x-9},6V-96C{x-9},-106 {x+9},-106 {x+9},-96V6Z', 'pine_w').fill(f'M{x+2},6V-101L{x+9},-96V6Z', 'pine_w2', 0)
    a.fill('M-139,-30C-139,-62 -120,-62 -100,-62H100C126,-62 139,-58 139,-30Z', 'quilt').fill('M-139,-44C-139,-74 -78,-76 -72,-50C-90,-40 -124,-38 -139,-44Z', 'white').fill('M-66,-30C-62,-60 -50,-70 -30,-70H110C132,-70 139,-54 139,-30V-12H-66Z', 'sea2')
    for i, x in enumerate(range(-46, 136, 34)): a.add(shape(('star', 'moon', 'heart')[i % 3], ('gold1', 'white', 'pinkf')[i % 3]), x, -48 + 9 * (i % 2), .42, False, 14 * (-1) ** i)
    a.stroke('M-62,-34C-58,-56 -48,-64 -30,-66', 'sea3', 5).fill('M-157,-28H157V-6H-157Z', 'pine_w').fill('M-157,-28H157V-21H-157Z', 'pine_w1', 0).line('M-120,-13H-60M-20,-12H50M86,-13H130', .4); return a.fill('M-157,-6H-137V6H-157ZM137,-6H157V6H137Z', 'pine_w2', .8)
part('low_bed', bed())
part('rug', Art().ell(0, -4, 170, 15, 'red').ell(0, -6, 136, 11, 'cream', .5).ell(0, -7, 100, 8, 'teal', .5).ell(0, -8, 58, 5, 'gold', .5).line('M-170,-2l-14,4M170,-2l14,4M-166,3l-13,7M166,3l13,7', .6))
def block(ch, c): return Art().fill('M-24,-48H24V0H-24Z', 'pine_w1').fill('M-19,-43H19V-5H-19Z', c, .6).add(letter(ch, 'white', 34), 0, -24)
part('toy_blocks', Art().add(block('A', 'red'), -28, 4).add(block('B', 'teal'), 26, 4).add(block('C', 'gold2'), 0, -45, 1, False, 6)); part('toy_block', block('F', 'streak').__class__().add(block('F', 'streak'), 0, 4))
part('toy_ball', Art().ell(0, -30, 30, 30, 'red').fill('M0,-60C-22,-48 -22,-12 0,0C-10,-14 -10,-46 0,-60Z', 'white', .5).fill('M0,-60C22,-48 22,-12 0,0C10,-14 10,-46 0,-60Z', 'gold', .5).ell(-14, -42, 5, 6, 'blush', 0), (0, 0), motion=[sway(7, 3.3)])
part('stacking_rings', Art().fill('M-4,-100H4V0H-4Z', 'pine_w', .8).ell(0, -102, 10, 10, 'red', .8).fill('M-46,4C-50,-20 50,-20 46,4Z', 'pine_w').ell(0, -24, 40, 12, 'streak').ell(0, -44, 33, 11, 'sea2').ell(0, -62, 27, 10, 'teal').ell(0, -78, 20, 9, 'gold'))
def train():
    a = Art(); wheel = lambda x, r: a.ell(x, -r + 4, r, r, 'dark', .8).ell(x, -r + 4, r * .6, r * .6, 'gold', .5).ell(x, -r + 4, r * .2, r * .2, 'dark', 0)
    a.fill('M40,-56H104C116,-56 116,-18 104,-18H40Z', 'red').fill('M20,-86H56V-18H20Z', 'teal').fill('M12,-96H64V-86H12Z', 'gold', .9).fill('M28,-76H48V-54H28Z', 'glow_paper', .7).fill('M84,-56L80,-84H102L98,-56Z', 'dark', .8)
    for x0, c, t in ((-60, 'gold', 'leaf'), (-140, 'sea2', 'orange')): a.fill(f'M{x0-32},-48H{x0+34}V-18H{x0-32}Z', c).add(shape('star', 'white'), x0, -33, .5).stroke(f'M{x0+34},-24h16', 'dark', 4), [a.ell(x0 - 20 + 20 * k, -54, 11, 10, q, .7) for k, q in enumerate((t, 'pinkf', 'cream'))]
    [wheel(*q) for q in ((36, 15), (66, 12), (94, 12), (-78, 11), (-42, 11), (-158, 11), (-122, 11))]; return a
part('toy_train', train())
def books():
    a = Art(); a.fill('M-86,6V-190H86V6Z', 'pine_w').fill('M-76,-180H76V-126H-76ZM-76,-116H76V-62H-76ZM-76,-52H76V-6H-76Z', 'pine_w2', .7); r = random.Random(4); cs = ('red', 'teal', 'gold', 'streak', 'sea2', 'orange', 'cream', 'pinkf2')
    for j, b in enumerate((-126, -62)):
        x = -72; i = 0
        while x < (38 if j else 62): w = r.choice((10, 13, 16)); h = r.uniform(34, 48); a.fill(f'M{x},{b}V{b-h}H{x+w}V{b}Z', cs[(i * 3 + j) % 8], .7).fill(f'M{x+2},{b-h*.75}H{x+w-2}V{b-h*.62}H{x+2}Z', 'white', 0); x += w + 1; i += 1
    a.ell(56, -78, 15, 15, 'gold', .8).ell(47, -92, 5, 5, 'gold', .8).ell(65, -92, 5, 5, 'gold', .8).ell(52, -80, 1.8, 1.8, 'dark', 0).ell(60, -80, 1.8, 1.8, 'dark', 0); a.fill('M-70,-6V-40H-18V-6Z', 'red', .8).fill('M-10,-6V-34H28V-6Z', 'teal', .8).ell(52, -22, 16, 16, 'orange', .8).add(shape('heart', 'white'), -44, -23, .6).add(shape('moon', 'white'), 9, -20, .5)
    return a.fill('M-94,-200H94V-188H-94Z', 'pine_w1', .9)
part('book_shelf', books())
def boat(): return Art().fill('M-40,-14H40L28,6H-28Z', 'red').fill('M-3,-78H3V-14H-3Z', 'pine_w', .7).fill('M6,-74C34,-60 38,-34 36,-22H6Z', 'white', .8).fill('M-6,-66L-30,-22H-6Z', 'gold', .8)
part('toy_boat', boat()); part('toy_giraffe', Art().fill('M-70,8C-40,24 40,24 70,8L64,2C36,14 -36,14 -64,2Z', 'pine_w2').fill('M-36,10L-30,-46H-18L-20,14ZM20,14L18,-46H30L36,10Z', 'dry1', .9).fill('M-38,-44C-40,-74 -14,-78 6,-76L22,-140C24,-152 40,-150 40,-140L36,-60C34,-44 -30,-36 -38,-44Z', 'dry1').fill('M20,-134C18,-156 36,-162 44,-154L66,-142C70,-132 58,-126 40,-130Z', 'dry1', .9).stroke('M30,-156L28,-170M38,-158L40,-172', 'dry2', 4).ell(44, -146, 2.6, 3, 'dark', 0).ell(-20, -62, 9, 7, 'dry2', 0).ell(4, -58, 8, 8, 'dry2', 0).ell(26, -84, 6, 8, 'dry2', 0).ell(30, -112, 5, 7, 'dry2', 0).ell(18, -62, 5, 5, 'dry2', 0).stroke('M-38,-66C-48,-60 -48,-50 -46,-42', 'dry2', 4), (0, 16), motion=[sway(5, 2.9)])
def mobile_arm(): return Art().stroke('M0,-10V40', 'dark', 2.6).stroke('M-88,46Q0,30 88,46', 'pine_w', 6).ell(0, 38, 7, 7, 'gold', .8)
part('mobile_arm', mobile_arm(), motion=[sway(2, 5.3)])
for i, (c, d) in enumerate((('red', 'red2'), ('gold1', 'gold'), ('teal', 'teal2'))): part(f'mobile_crane_{i+1}', Art().stroke(f'M0,0V{44+14*i}', 'dark', 2).add(crane(c, d), 0, 66 + 14 * i, .62), motion=[sway(6, 3.1 + .7 * i), squash(6.1 + i, x=(.55, 1))])
def bunting():
    a = Art(); c = curve((-300, 0), (-150, 56), (150, 56), (300, 0), n=40); a.fill(taper(c, [3] * 40), 'dark', 0)
    for i in range(11): p, q = c[1 + int(i * 3.5)], c[3 + int(i * 3.5)]; a.fill(f'M{p[0]},{p[1]}L{q[0]+4},{q[1]}L{(p[0]+q[0])/2+2},{(p[1]+q[1])/2+36}Z', ('red', 'white', 'teal', 'gold', 'streak2', 'orange')[i % 6], .8)
    return a
part('bunting', bunting(), motion=[bend(.018, 4.2, 1.2, .3)], gust=True)
part('moon_light', Art().fill('M12,-40C-44,-34 -44,34 12,40C-12,20 -12,-20 12,-40Z', 'glow_core').ell(-14, 6, 2.6, 2.6, 'dark', 0).stroke('M-20,18q6,5 12,0', 'dark', 2.2), motion=[squash(4.7, x=(.97, 1.03), y=(.97, 1.03))])
part('paper_star_lamp', Art().stroke('M0,-10V44', 'dark', 2.6).add(Art().fill(star(8, 50, 28), 'glow_paper').fill(star(8, 28, 15), 'glow_core', 0).line('M0,-50V50M-50,0H50M-35,-35L35,35M35,-35L-35,35', .4), 0, 90), motion=[sway(3, 4.4)], gust=True)
def door(opened):
    a = Art(); a.fill('M-74,6V-96C-74,-172 74,-172 74,-96V6Z', 'stone').fill('M-56,6V-94C-56,-146 56,-146 56,-94V6Z', 'nurs' if opened else 'pine_w'); [a.line(f'M{74*math.cos(t):.0f},{-98-56*math.sin(t):.0f}L{56*math.cos(t):.0f},{-96-38*math.sin(t):.0f}', .6) for t in np.linspace(.2, 2.94, 7)]
    if opened: a.add(shape('star', 'gold'), 10, -92, .8).add(letter('F', 'red', 40), -14, -50, 1, False, -8).add(shape('heart', 'streak'), 26, -46, .7).fill('M-56,6V-94C-56,-112 -70,-126 -84,-130V22Z', 'pine_w').line('M-66,-116V10', .5).ell(-76, -48, 4, 4, 'gold', .8)
    else: [a.line(f'M{x},-128V4', .5) for x in (-28, 0, 28)]; a.add(shape('star', 'gold1'), 0, -86, .8).ell(38, -50, 6, 6, 'gold', .8).fill('M-56,-112L-10,-108V-100L-56,-103ZM-56,-26L-10,-24V-16L-56,-17Z', 'iron2', .6)
    return a.ell(-68, 0, 22, 9, 'leaf', .6).ell(64, 2, 26, 9, 'leaf2', .6)
part('nursery_door_closed', door(False)); part('nursery_door_open', door(True))

# ---- the room: x 6 to 13, y 2 to 6
def P(n, x, y, **k): place(S, n, x, y, **k)
P('nursery_wall', 9.5, 5.98); P('bunting', 10.6, 2.2, scale=.72); P('moon_light', 7.25, 3.4); P('handprints', 8.35, 4.95, scale=.8); P('book_shelf', 12.25, 6.0, scale=.92); P('toy_boat', 12.4, 6 - 1.31, scale=.62); P('paper_star_lamp', 11.6, 2.05, scale=.8)
P('mobile_arm', 7.45, 2.05, tag='mobile', scale=.8); [P(f'mobile_crane_{i+1}', 7.45 + q * .5, 2.05 + (.262 if q else .23), parent='mobile', scale=.8) for i, q in enumerate((-1, 0, 1))]
P('low_bed', 7.3, 6., scale=.98); P('rug', 9.75, 6.02, scale=.9); P('toy_blocks', 11.2, 6., scale=.75); P('toy_ball', 8.65, 6, scale=.7)
S = 'nursery_more'
for i, n in enumerate(('nursery_door_closed', 'nursery_door_open', 'toy_train', 'stacking_rings', 'toy_giraffe', 'toy_block')): P(n, 1.2 + 1.8 * i, 6)
if __name__ == '__main__': export(sys.argv[1], sys.argv[2:])
