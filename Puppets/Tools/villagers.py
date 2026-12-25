"""Turns the frames written by VillagerPreview into pictures or a film, without a Mac.

Usage: villagers.py row    FOLDER OUT.png SCENE TIME FROM TO [HEIGHT]      one moment of the street, between two places in tiles
       villagers.py strip  FOLDER OUT.png TIME,TIME,... SCENE [SCENE...]   one row for each scene
       villagers.py film   FOLDER OUT.mp4 SCENE[:FROM-TO] [SCENE...]
Needs numpy, skia-python and ffmpeg.
"""
import struct, subprocess, sys
from pathlib import Path
import numpy as np, skia
from preview import VERTEX, PAPER, inks
GROUND, LINE = (0xb0, 0x6a, 0x48), (0x14, 0x28, 0x4a)

def frames(folder, scene):
    """Yields (time, middle) and every figure's mesh."""
    data = (folder / f'{scene}.bin').read_bytes(); at = 0
    while at < len(data):
        head = struct.unpack_from('<8f', data, at); n = struct.unpack_from('<i', data, at + 32)[0]; at += 36; meshes = []
        for _ in range(n):
            nv, ni = struct.unpack_from('<2i', data, at); at += 8
            v = np.frombuffer(data, VERTEX, nv, at); at += v.nbytes; i = np.frombuffer(data, '<u4', ni, at); at += i.nbytes; meshes.append((v, i))
        yield head[:2], meshes

def draw(canvas, table, meshes, scale, left, floor, size, line=.0115):
    """`left` is the place at the left edge in tiles, and `floor` is the ground's height in pixels."""
    paint = skia.Paint(AntiAlias=True); paint.setColor(skia.Color(*GROUND)); canvas.drawRect(skia.Rect.MakeLTRB(0, floor, size[0], size[1]), paint)
    paint.setColor(skia.Color(*LINE)); canvas.drawRect(skia.Rect.MakeXYWH(0, floor - 1, size[0], 3), paint)
    canvas.save(); canvas.translate(-left * scale, floor); canvas.scale(scale, scale)
    for v, i in meshes:
        p = (v['position'] + v['offset'] * line)[i]; c = table[v['ink'][i]].astype(np.uint32); colours = 0xff000000 | c[:, 0] << 16 | c[:, 1] << 8 | c[:, 2]
        pts = [skia.Point(*q) for q in p.tolist()]
        canvas.drawVertices(skia.Vertices(skia.Vertices.kTriangles_VertexMode, pts, pts, colours.tolist()), skia.Paint(), skia.BlendMode.kDst)
    canvas.restore()

def picture(size, paint, smooth=2):
    big = skia.Surface(size[0] * smooth, size[1] * smooth); c = big.getCanvas(); c.clear(skia.Color(*PAPER)); c.scale(smooth, smooth); paint(c)
    out = skia.Surface(*size); out.getCanvas().drawImageRect(big.makeImageSnapshot(), skia.Rect.MakeWH(*size), skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear)); return out

def row(folder, out, scene, time, a, b, height='420'):
    a, b, h = float(a), float(b), int(height); scale = h / 1.35; size = (int((b - a) * scale), h)
    meshes = next(m for t, m in frames(folder, scene) if t[0] >= float(time) - 1e-4)
    picture(size, lambda c: draw(c, inks(folder), meshes, scale, a, h * .92, size)).makeImageSnapshot().save(str(out))

def strip(folder, out, times, *scenes, cell=300):
    times = [float(t) for t in times.split(',')]; table = inks(folder); size = (cell * len(times), cell * len(scenes))
    def paint(c):
        for y, scene in enumerate(scenes):
            left = list(times)
            for (t, middle), meshes in frames(folder, scene):
                if left and t >= left[0] - 1e-4:
                    c.save(); c.translate((len(times) - len(left)) * cell, y * cell); c.clipRect(skia.Rect.MakeWH(cell, cell))
                    draw(c, table, meshes, cell / 1.3, middle - .5, cell * .92, (cell, cell)); c.restore(); left.pop(0)
    picture(size, paint).makeImageSnapshot().save(str(out))

def film(folder, out, *scenes, size=(1280, 720)):
    table = inks(folder); scale = size[1] / 1.7
    pipe = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '%dx%d' % size, '-r', '60', '-i', '-', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(out)], stdin=subprocess.PIPE)
    for scene in scenes:
        scene, _, part = scene.partition(':'); start, end = map(float, part.split('-')) if part else (0, 1e9)
        for (t, middle), meshes in frames(folder, scene):
            if not start - 1e-4 <= t < end - 1e-4: continue
            pipe.stdin.write(picture(size, lambda c: draw(c, table, meshes, scale, middle - size[0] / scale / 2, size[1] * .9, size)).toarray(colorType=skia.kRGBA_8888_ColorType).tobytes())
    pipe.stdin.close(); pipe.wait()

if __name__ == '__main__':
    mode, folder, out, *rest = sys.argv[1:]; {'row': row, 'strip': strip, 'film': film}[mode](Path(folder), Path(out), *rest)
