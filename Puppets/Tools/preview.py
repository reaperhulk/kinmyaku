"""Turns the frames written by PuppetPreview into a contact sheet or a film, without a Mac.

Usage: preview.py sheet FOLDER OUT.png SCENE:TIME,TIME,... [SCENE:TIME,...]
       preview.py film FOLDER OUT.mp4 SCENE [SCENE...]
Needs numpy, skia-python and ffmpeg.
"""
import struct, subprocess, sys
from pathlib import Path
import numpy as np, skia

SMOOTH = 3                      # drawn larger and scaled down, in place of the game's multisampling
PAPER, GROUND = (0xe2, 0xcc, 0x98), (0xb0, 0x6a, 0x48)
COLOURS = {'#': (0x14, 0x28, 0x4a), 'B': (0x5f, 0x7a, 0x88), 'h': (0x5f, 0x7a, 0x88), '~': (0x5c, 0x9a, 0xa8), 'v': (0x7a, 0x68, 0x98)}

def inks(folder):
    table = np.zeros((256, 3), np.uint8)
    for row in (folder / 'inks.txt').read_text().split('\n'):
        n, h = row.split(); h = int(h, 16); table[int(n)] = (h >> 16, h >> 8 & 255, h & 255)
    return table

VERTEX = np.dtype([('position', '<f4', 2), ('offset', '<f4', 2), ('ink', '<u4'), ])
def frames(folder, scene):
    """Yields (time, x, y, lamp x, lamp y, brightness, fade), broken tiles and meshes."""
    data = (folder / f'{scene}.bin').read_bytes(); at = 0
    while at < len(data):
        head = struct.unpack_from('<8f', data, at); at += 32
        broken = np.frombuffer(data, '<i4', int(head[7]) * 2, at).reshape(-1, 2); at += broken.nbytes; meshes = []
        for _ in range(2):
            nv, ni = struct.unpack_from('<2i', data, at); at += 8
            v = np.frombuffer(data, VERTEX, nv, at); at += v.nbytes; i = np.frombuffer(data, '<u4', ni, at); at += i.nbytes; meshes.append((v, i))
        yield head[:7], broken, meshes

def draw(canvas, table, rows, frame, scale, centre, size, line):
    (_, px, py, lx, ly, light, fade), broken, meshes = frame; w, h = size; dug = {tuple(b) for b in broken}
    canvas.save(); canvas.translate(w / 2 - centre[0] * scale, h / 2 - centre[1] * scale); canvas.scale(scale, scale)
    paint = skia.Paint(AntiAlias=True)
    paint.setColor(skia.Color(255, 214, 122, int(110 * light))); canvas.drawCircle(lx, ly, .34, paint)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != '.' and (x, y) not in dug:
                paint.setColor(skia.Color(*COLOURS.get(c, GROUND))); canvas.drawRect(skia.Rect.MakeXYWH(x, y, 1.005, 1.005), paint)
    for v, i in meshes:
        if not len(i): continue
        p = (v['position'] + v['offset'] * line)[i]; c = table[v['ink'][i]].astype(np.uint32); colours = 0xff000000 | c[:, 0] << 16 | c[:, 1] << 8 | c[:, 2]
        pts = [skia.Point(*q) for q in p.tolist()]
        mesh = skia.Vertices(skia.Vertices.kTriangles_VertexMode, pts, pts, colours.tolist())
        canvas.drawVertices(mesh, skia.Paint(), skia.BlendMode.kDst)
    canvas.restore()

def picture(size, paint):
    big = skia.Surface(size[0] * SMOOTH, size[1] * SMOOTH); c = big.getCanvas(); c.clear(skia.Color(*PAPER)); c.scale(SMOOTH, SMOOTH); paint(c)
    out = skia.Surface(*size); out.getCanvas().drawImageRect(big.makeImageSnapshot(), skia.Rect.MakeWH(*size), skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear)); return out

def sheet(folder, out, asks, cell=300, across=6):
    table, shots = inks(folder), []
    for ask in asks:
        scene, times = ask.split(':'); times = [float(t) for t in times.split(',')]; rows = (folder / f'{scene}.txt').read_text().split('\n'); left = list(times)
        for f in frames(folder, scene):
            if left and f[0][0] >= left[0] - 1e-4: shots.append((rows, f)); left.pop(0)
    size = (across * cell, -(-len(shots) // across) * cell)
    def paint(c):
        for k, (rows, f) in enumerate(shots):
            c.save(); c.translate(k % across * cell, k // across * cell); c.clipRect(skia.Rect.MakeWH(cell, cell))
            draw(c, table, rows, f, cell * .72, (f[0][1], f[0][2] - .5), (cell, cell), .013); c.restore()
    picture(size, paint).makeImageSnapshot().save(str(out))

def film(folder, out, scenes, size=(960, 720), scale=430):
    table = inks(folder); pipe = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '%dx%d' % size, '-r', '60', '-i', '-', '-c:v', 'libx264', '-crf', '17', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(out)], stdin=subprocess.PIPE)
    for scene in scenes:
        rows = (folder / f'{scene}.txt').read_text().split('\n'); x = y = None
        for f in frames(folder, scene):
            if f[0][0] < .8: x, y = f[0][1], f[0][2] - .6; continue
            x += (f[0][1] - x) * .08; y += (f[0][2] - .6 - y) * .14
            pipe.stdin.write(picture(size, lambda c: draw(c, table, rows, f, scale, (x, y), size, .0105)).toarray(colorType=skia.kRGBA_8888_ColorType).tobytes())
    pipe.stdin.close(); pipe.wait()

if __name__ == '__main__':
    mode, folder, out, *rest = sys.argv[1:]; {'sheet': sheet, 'film': film}[mode](Path(folder), Path(out), rest)
