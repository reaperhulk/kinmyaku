"""What goes off and what lands hard. Usage: bursts.py PARTSDIR      writes PARTSDIR/Bursts, which pack.py puts into Extras

blast_1..4       a festival cracker, one picture after another within a third of a second, 3.5 tiles across, about its middle:
                 the flash, the burst with torn paper, the ring of paper and smoke, and the last smoke and scraps
dust_ring_1..3   dust that runs out along the floor from a heavy landing, 4 tiles wide, standing on the middle of its lower edge
All are drawn at half size and placed at scale 2: they are gone in a moment, and Extras is held in memory everywhere.
"""
from parts import *
from cedar_roots import blob, path
PARTS.clear(); PLACES.clear()
PAL.update(dict(smk='#8c8a94', smk1='#c4bca8', smk2='#565870', smk3='#3c4060', pap='#c4442f', pap1='#ecd8a4', pap2='#d8a03c', pap3='#2f5f84', dst='#cdb488', dst1='#ecdcb0', dst2='#96805f'))
def half(name, a): return part(name, Art().add(a, 0, 0, .5), weight=1.5)
def star(n, R, r0, seed, turn=0., rough=.25):
    r = random.Random(seed); return [(q * math.cos(turn + i * math.pi / n), q * math.sin(turn + i * math.pi / n)) for i in range(2 * n) for q in ((R * r.uniform(1 - rough, 1) if i % 2 == 0 else r0 * r.uniform(.85, 1.1)),)]
def scrap(a, r, x, y, q, c):
    """A torn bit of printed paper, bent a little."""
    g = r.uniform(0, 6.283); w, h = q * r.uniform(.8, 1.2), q * r.uniform(.45, .7); P = [(-w, -h), (-w * .2, -h * 1.3), (w, -h * .8), (w * .75, -h * .1), (w * 1.05, h * .7), (0, h * 1.2), (-w * .9, h)]
    T = [(x + u * math.cos(g) - v * math.sin(g), y + u * math.sin(g) + v * math.cos(g)) for u, v in P]; a.poly(T, c, .7); a.poly([T[1], T[2], T[3], T[4]], 'pap1' if c != 'pap1' else 'cream2', 0)
def paper(a, seed, n, r0, r1, q0, q1, drop=0.):
    r = random.Random(seed)
    for i in range(n): t = (i + r.uniform(-.3, .3)) * math.tau / n; R = r.uniform(r0, r1); scrap(a, r, R * math.cos(t), R * math.sin(t) + drop * r.random(), r.uniform(q0, q1), ('pap', 'pap', 'pap1', 'pap2', 'pap3')[i % 5])
def cloud(a, x, y, q, seed, k=1.):
    """One ball of smoke in three cuts, lit from the middle of the burst."""
    d = math.hypot(x, y) or 1; u, v = -x / d, -y / d; a.poly(blob(seed, q, q * .9, .09) + [x, y], 'smk', k); a.poly(blob(seed + 1, q * .72, q * .62, .09) + [x + u * q * .2, y + v * q * .2], 'smk1', 0)
    a.fill(taper([(x + q * .86 * math.cos(t), y + q * .78 * math.sin(t)) for t in np.linspace(math.atan2(-v, -u) - .9, math.atan2(-v, -u) + .9, 14)], q * .24 * np.sin(np.linspace(.1, 3.04, 14))), 'smk2', 0)
def rays(a, seed, n, r0, r1, w, c):
    r = random.Random(seed)
    for i in range(n): t = (i + r.uniform(-.25, .25)) * math.tau / n; q0, q1 = r0 * r.uniform(.9, 1.1), r1 * r.uniform(.7, 1.05); a.fill(taper([(q * math.cos(t), q * math.sin(t)) for q in np.linspace(q0, q1, 10)], w * np.sin(np.linspace(.25, 3.1, 10))), c, .5)
a = Art(); rays(a, 1, 14, 40, 150, 9, 'glow_lava'); a.poly(star(11, 132, 74, 2), 'glow_lava', 1).poly(star(10, 100, 56, 3, .2), 'glow_hot', 0).poly(star(9, 66, 40, 4, .1), 'white', 0); paper(a, 5, 9, 96, 132, 10, 15); half('blast_1', a)
a = Art(); [cloud(a, 112 * math.cos(t), 104 * math.sin(t), 46 + 8 * math.sin(5 * t), 10 + i) for i, t in enumerate(np.linspace(.2, 6.48, 10)[:-1])]
a.poly(star(13, 172, 96, 6, .1), 'pap', 1).poly(star(12, 142, 84, 7, .3), 'glow_lava', .5).poly(star(11, 104, 60, 8), 'glow_hot', 0).poly(star(8, 56, 34, 9, .3), 'white', 0); rays(a, 2, 15, 150, 238, 8, 'glow_hot'); paper(a, 10, 17, 128, 214, 11, 17); half('blast_2', a)
a = Art(); [cloud(a, 146 * math.cos(t), 134 * math.sin(t), 48 + 12 * math.sin(4 * t + 1), 30 + i) for i, t in enumerate(np.linspace(0, 6.283, 14)[:-1])]
rays(a, 3, 13, 78, 112, 7, 'glow_lava'); rays(a, 4, 17, 206, 244, 5, 'glow_core'); paper(a, 11, 22, 92, 226, 11, 17, 16); half('blast_3', a)
a = Art(); r = random.Random(12)
for i, t in enumerate(np.linspace(.3, 6.58, 12)[:-1]):                # thin curls, open on the inside
    x, y, q = 166 * math.cos(t), 146 * math.sin(t) - 18, 24 + 16 * r.random(); g = t + r.uniform(-.5, .5); u = np.linspace(g - 1.7, g + 1.5, 26); k = np.linspace(1, .62, 26)
    c = [(x + q * v * math.cos(w), y + q * v * .86 * math.sin(w)) for v, w in zip(k, u)]; W = q * .62 * np.sin(np.linspace(.12, 3.0, 26)) ** .8; a.fill(taper(c, W), 'smk', .7).fill(taper([(m - math.cos(w) * q * .07, n - math.sin(w) * q * .07) for (m, n), w in zip(c, u)], W * .45), 'smk1', 0)
paper(a, 13, 18, 90, 226, 9, 14, 46); rays(a, 5, 9, 120, 134, 4, 'glow_lava'); half('blast_4', a)

# ---- dust along the floor: one rolling bank on each side, higher in front, thinning to a tail toward the middle
def ring(w, inner, h, n, seed, scraps):
    a = Art(); r = random.Random(seed)
    for s in (-1, 1):
        heads = []
        for i in range(n):
            k = i / (n - 1); q = h * (.10 + .20 * k ** .8) * r.uniform(.82, 1.15); heads.append((s * (inner + (w - inner - h * .22) * k), -q * .7 - h * .30 * k * r.random(), q))
        heads += [(s * (w - h * r.uniform(.3, .75)), -h * r.uniform(.42, .68), h * r.uniform(.17, .25)) for _ in range(3)] if h > 60 else []
        def ball(x, y, q, m): p = blob(m, q * 1.12, q, .06) + [x, y]; p[:, 1] = np.minimum(p[:, 1], 2); return p
        [a.poly(ball(*b, seed * 20 + m), 'dst', 1.1) for m, b in enumerate(heads)]; [a.poly(ball(b[0], b[1], b[2] * .99, seed * 20 + m), 'dst', 0) for m, b in enumerate(heads)]
        for m, (x, y, q) in enumerate(heads):                          # each head: light above and in front, a curl of shade below
            a.poly(blob(seed * 30 + m, q * .72, q * .50, .07) + [x + s * q * .16, y - q * .30], 'dst1', 0)
            q > h * .16 and a.line(path([(x - s * q * .74 * math.cos(t), y + q * .70 * math.sin(t)) for t in np.linspace(-.5, 1.5, 12)]), .55)
        a.fill(taper([(s * x, -h * .05) for x in np.linspace(inner, w * .92, 16)], h * .12 * np.sin(np.linspace(.2, 3., 16))), 'dst2', 0)
        for _ in range(scraps): x, y, q = s * r.uniform((inner + w) / 2, w * 1.02), -r.uniform(h * .75, h * 1.15), r.uniform(2.6, 5.5); a.poly(blob(r.randrange(99), q, q * .8, .15) + [x, y], 'dst2', .5)
    return a
for i, q in enumerate(((130, 6, 112, 7, 3, 4), (212, 40, 100, 9, 4, 5), (276, 120, 66, 9, 5, 5))): half(f'dust_ring_{i+1}', ring(*q))
if __name__ == '__main__': export(sys.argv[1] + '/Bursts', sys.argv[2:])
