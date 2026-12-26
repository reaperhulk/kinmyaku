"""Round pictures of Finn and Elara for their find cards, from stills of the characters' own preview.
Usage: portraits.py OUTDIR   (writes Portraits/finn.png and elara.png, 86 points across at 3x)"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

HERE, SIZE, BIG = Path(__file__).parent, 258, 4
INK, LIGHT, PALE = (0x14, 0x28, 0x4a), (0xee, 0xc8, 0x78), (0xf3, 0xdd, 0xa6)
# Where the circle sits on each still: middle and radius.
CIRCLES = dict(finn=(254, 258, 222), elara=(175, 158, 172))


def cut(still):
    """The still without its flat backdrop. The key line round the figure keeps the fill outside."""
    im = still.convert('RGB'); marks = im.copy(); hole = (255, 0, 255)
    for at in [(x, y) for x in range(0, im.width, 6) for y in (0, im.height - 1)] + [(x, y) for y in range(0, im.height, 6) for x in (0, im.width - 1)]:
        r, g, b = marks.getpixel(at)
        if r > 215 and 185 < g < 215 and 120 < b < 160: ImageDraw.floodfill(marks, at, hole, thresh=26)
    alpha = Image.new('L', im.size, 255)
    alpha.putdata([0 if p == hole else 255 for p in marks.getdata()])
    return im, alpha


def portrait(name):
    x, y, r = CIRCLES[name]
    im, alpha = cut(Image.open(HERE / 'portraits' / f'{name}.png'))
    side = SIZE * BIG; k = side / (2 * r)
    box = (x - r, y - r, x + r, y + r)
    face, shape = (p.crop(box).resize((side, side), Image.LANCZOS) for p in (im, alpha))
    back = Image.new('RGB', (side, side), LIGHT); d = ImageDraw.Draw(back)
    d.ellipse([side * .16, side * .12, side * .84, side * .8], fill=PALE)                     # lamplight behind the head
    back.paste(face, (0, 0), shape)
    d.ellipse([10, 10, side - 11, side - 11], outline=INK, width=30)
    disc = Image.new('L', (side, side)); ImageDraw.Draw(disc).ellipse([10, 10, side - 11, side - 11], fill=255)
    back.putalpha(disc)
    return back.resize((SIZE, SIZE), Image.LANCZOS)


if __name__ == '__main__':
    out = Path(sys.argv[1]) / 'Portraits'; out.mkdir(parents=True, exist_ok=True)
    for name in CIRCLES: portrait(name).save(out / f'{name}.png')
