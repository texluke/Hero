#!/usr/bin/env python3
"""The two bosses from the original sprites (Daniel Remar)

Usage: make_bosses.py [--preview FILE.png]

TETRON: resources/tetron.bin

resources/original/hero/spr_tetron.bmp (Daniel Remar) holds 4 poses of 24x40
squares, drawn at twice the size: 48x80 pixels. Here the squares are doubled
with smoothed corners (Scale2x) and the height is squeezed to 63 pixels, taking
away the rows most similar to the next one: the pose is then 2 x 3 C64 sprites.
Output: for every pose 6 sprites of 64 bytes, row by row, left to right.

ANNIHILATOR: resources/annihilator.bin, 4 poses (still, blinking, left, right) of
16x16 squares, one C64 sprite each, to be shown expanded: 32x32 pixels, as the
original.
"""
import os, sys
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SRC = os.path.join(ROOT, 'resources', 'original', 'hero', 'spr_tetron.bmp')
DST = os.path.join(ROOT, 'resources', 'tetron.bin')
POSES, W, H, ROWS = 4, 24, 40, 63

def scale2x(g):
    at = lambda y, x: g[y][x] if 0 <= y < H and 0 <= x < W else 0
    out = [[0] * (2 * W) for _ in range(2 * H)]
    for y in range(H):
        for x in range(W):
            u, l, c, r, d = at(y - 1, x), at(y, x - 1), at(y, x), at(y, x + 1), at(y + 1, x)
            q = [c] * 4
            if u != d and l != r:
                q = [l if l == u else c, r if u == r else c, l if l == d else c, r if d == r else c]
            out[2 * y][2 * x:2 * x + 2] = q[:2]
            out[2 * y + 1][2 * x:2 * x + 2] = q[2:]
    return out

def squeeze(g, rows, gap=3):
    """remove len(g) - rows rows, at least gap apart, with the smallest change"""
    n, k = len(g), len(g) - rows
    cost = [sum(a != b for a, b in zip(g[i], g[i + 1])) if i + 1 < n else 99 for i in range(n)]
    best = {(0, -gap): (0, ())}                 # (removed, last) -> cost, rows
    for i in range(1, n):
        for (c, last), (v, gone) in list(best.items()):
            if c < k and i - last >= gap:
                t = (c + 1, i)
                if t not in best or best[t][0] > v + cost[i]: best[t] = (v + cost[i], gone + (i,))
    gone = min(v for (c, _), v in best.items() if c == k)[1]
    return [r for i, r in enumerate(g) if i not in gone]

img = Image.open(SRC).convert('RGB')
poses = [squeeze(scale2x([[int(img.getpixel((p * 2 * W + 2 * x, 2 * y))[1] > 128) for x in range(W)]
                          for y in range(H)]), ROWS) for p in range(POSES)]
data = b''
for g in poses:
    for r in range(0, ROWS, 21):
        for c in (0, 24):
            data += bytes(sum(g[r + y][c + b * 8 + i] << (7 - i) for i in range(8)) for y in range(21) for b in range(3)) + b'\0'
open(DST, 'wb').write(data)
print(f'{DST}: {POSES} poses, {len(data) // 64} sprites')

img = Image.open(os.path.join(ROOT, 'resources', 'original', 'hero', 'spr_annihilator.bmp')).convert('RGB')
data = b''
for p in range(4):
    g = [[0] * 24 for _ in range(21)]
    for y in range(16):
        for x in range(16): g[y + 2][x + 4] = int(img.getpixel((p * 32 + 2 * x, 2 * y))[1] > 128)
    data += bytes(sum(row[b * 8 + i] << (7 - i) for i in range(8)) for row in g for b in range(3)) + b'\0'
open(os.path.join(ROOT, 'resources', 'annihilator.bin'), 'wb').write(data)

if '--preview' in sys.argv:
    o = Image.new('1', (POSES * 56, ROWS + 8))
    for p, g in enumerate(poses):
        for y, row in enumerate(g):
            for x, v in enumerate(row): o.putpixel((p * 56 + 4 + x, y + 4), v)
    o.resize((o.width * 5, o.height * 5), 0).save(sys.argv[sys.argv.index('--preview') + 1])
