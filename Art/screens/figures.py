"""Stills of the miner and the animals, from the frames that PuppetPreview and CreaturePreview write.

Neither skia nor a Mac is needed: the triangles are filled at four times the size and scaled down.
"""
import struct
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
VERTEX = np.dtype([('position', '<f4', 2), ('offset', '<f4', 2), ('ink', '<u4')])
BIG = 4

def inks(folder): return {int(n): tuple(int(h.rjust(6, '0')[i:i + 2], 16) for i in (0, 2, 4)) for n, h in (row.split() for row in (Path(folder) / 'inks.txt').read_text().split('\n'))}

def frame(folder, scene, time):
    """The first frame at or after `time`: its eight numbers (x and y of the feet come second and third) and its two meshes, the miner last."""
    data = (Path(folder) / f'{scene}.bin').read_bytes(); at = 0
    while at < len(data):
        head = struct.unpack_from('<8f', data, at); at += 32 + int(head[7]) * 8; meshes = []
        for _ in range(2):
            nv, ni = struct.unpack_from('<2i', data, at); at += 8; v = np.frombuffer(data, VERTEX, nv, at); at += v.nbytes; i = np.frombuffer(data, '<u4', ni, at); at += i.nbytes; meshes.append((v, i))
        if head[0] >= time - 1e-4: return head, meshes
    raise SystemExit(f'{scene} is shorter than {time} seconds')

def draw(size, table, mesh, at, origin, tile, line=.015, flip=False):
    """A clear sheet with one mesh on it. `at`, in tiles, lands on `origin`, in pixels; a tile is `tile` pixels; `line` is the key line in tiles."""
    v, i = mesh; im = Image.new('RGBA', (size[0] * BIG, size[1] * BIG), (0x14, 0x28, 0x4a, 0)); d = ImageDraw.Draw(im)
    if len(i):
        p = v['position'] + v['offset'] * line - np.array(at, 'f4'); p = p * [-1 if flip else 1, 1] * tile + origin; p = (p * BIG).tolist(); ink = v['ink'].tolist()
        for a, b, c in i.reshape(-1, 3).tolist(): d.polygon([*p[a], *p[b], *p[c]], fill=(*table[ink[a]], 255))
    return im.resize(size, Image.BOX)
