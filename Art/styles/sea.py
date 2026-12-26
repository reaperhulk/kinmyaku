"""Water as the old prints draw it: flat bands with cut lines, and hands of foam where it splashes.

Vector shapes like those in draw.py. The claws are for small things only: splashes, waterfalls, dug-out chips and dust.
There is no great wave in this game. The print is where the line, the inks and the paper come from, not what is shown.
"""
from scene import *

def claw(size, seed, n=4, lean=1):
    """A hand of foam reaching along +y from 0,0, each finger hooked at its tip."""
    r = random.Random(seed); a = Art()
    for i in range(n):
        s = (i / max(n - 1, 1) - .5) * 2; L = size * r.uniform(.75, 1.1) * (1 - .22 * abs(s)); x = s * size * .52; h = lean * size * r.uniform(.34, .50)
        c = curve((x * .5, -size * .1), (x * .9, L * .35), (x + h * .1, L * 1.12), (x + h, L * .74), n=16); a.fill(taper(c, size * np.interp(np.linspace(0, 1, 16), [0, .5, .85, 1], [.32, .23, .13, .03])), 'foam', .85)
    return a.ell(0, -size * .08, size * .40, size * .24, 'foam', 0)

def water(length, deep, seed, fill, line, rows=6, rise=0):
    """Calm water that repeats every `length`: a flat band `deep` high with long cut lines across it, thicker nearer by.
    rise: how far its top edge heaves. Without a fill, only the lines."""
    r = random.Random(seed); a = Art(); x = np.linspace(-40, length + 40, 140); u = x / length * math.tau; heave = lambda k: rise * (np.sin(2 * u + seed + k) + .4 * np.sin(5 * u + 2 * k))
    if fill: a.poly([*zip(x, heave(0)), (length + 40, deep), (-40, deep)], fill, .8 if rise else .5)
    for j in range(rows):
        k = (j + .7) / rows; y = deep * k ** 1.35; n = max(2, int(rows * .9 - j * .5))
        for i in range(n):
            w = length / n * r.uniform(.26, .44); c = (i + r.uniform(.2, .8)) * length / n; t = np.linspace(-1, 1, 26)
            for o in (-length, 0, length): p = c + o + w * t; a.fill(taper(np.stack([p, y + np.interp(p % length, x, heave(.5 * j)) + (1.5 + 2 * k) * np.sin(p / length * math.tau * 6 + j)], 1), (2.2 + 4.6 * k) * (1 - t * t) ** .7 + .2), line, 0)
    return a
