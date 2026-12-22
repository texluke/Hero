#!/usr/bin/env python3
"""The two bosses and the generator from the original sprites (Daniel Remar)

Usage: make_bosses.py [--preview FILE.png] [--force]

--force writes them in the SpritePad project (hero.spd), OVER what was drawn there,
and then makes the binaries (pack_sprites.py). Without it nothing is written.

TETRON: sprites $20-$37

resources/original/hero/spr_tetron.bmp (Daniel Remar) holds 4 poses of 24x40
squares, drawn at twice the size: 48x80 pixels. Here the squares are doubled
with smoothed corners (Scale2x) and the height is squeezed to 63 pixels, taking
away the rows most similar to the next one: the pose is then 2 x 3 C64 sprites.
Output: for every pose 6 sprites of 64 bytes, row by row, left to right.

ANNIHILATOR: sprites $14-$17, 4 poses (still, blinking, left, right) of
16x16 squares, one C64 sprite each, to be shown expanded: 32x32 pixels, as the
original.

GENERATOR: sprites $12 and $1C, 2 pictures of 21x21 squares (to be shown
expanded) that alternate, drawn again after the 14x14 ones of the original: the
big sphere with its dish and core, the smaller one with two shining arcs.
"""
import math, os, sys
from PIL import Image
import pack_sprites

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SRC = os.path.join(ROOT, 'resources', 'original', 'hero', 'spr_tetron.bmp')
WHITE = b'\x01'                             # last byte of a sprite in SpritePad: hires, white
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
new = {0x20 + i: data[i * 64:i * 64 + 64] for i in range(len(data) // 64)}

img = Image.open(os.path.join(ROOT, 'resources', 'original', 'hero', 'spr_annihilator.bmp')).convert('RGB')
data = b''
for p in range(4):
    g = [[0] * 24 for _ in range(21)]
    for y in range(16):
        for x in range(16): g[y + 2][x + 4] = int(img.getpixel((p * 32 + 2 * x, 2 * y))[1] > 128)
    data += bytes(sum(row[b * 8 + i] << (7 - i) for i in range(8)) for row in g for b in range(3)) + b'\0'
new.update({0x14 + i: data[i * 64:i * 64 + 64] for i in range(4)})

def sphere(radius, dark):
    g = [[0] * 24 for _ in range(21)]
    for y in range(21):
        for x in range(21):
            dx, dy = x - 10, y - 10
            g[y][x + 1] = int(math.hypot(dx, dy) <= radius and not dark(dx, dy))
    return g

def picture_1(dx, dy):
    dish = math.hypot(dx + 4, dy + 4)
    return dish <= 2.5 or abs(dx) + abs(dy) <= 1 or (dx, dy) in ((5, 6), (6, 5), (6, 6))

def picture_2(dx, dy):
    angle = math.degrees(math.atan2(-dy, dx)) % 180
    return 5.6 <= math.hypot(dx, dy) <= 7.0 and 18 <= angle <= 72

GEN = [sphere(10.4, picture_1), sphere(9.2, picture_2)]
for n, g in zip((0x12, 0x1C), GEN):
    new[n] = bytes(sum(row[b * 8 + i] << (7 - i) for i in range(8)) for row in g for b in range(3)) + b'\0'

if '--force' in sys.argv:
    head, sprites, rest = pack_sprites.read()
    sprites += [bytes(64)] * (max(new) + 1 - len(sprites))
    for n, s in new.items(): sprites[n] = s[:63] + WHITE
    pack_sprites.write(head, sprites, rest)
    pack_sprites.pack()
else: print('nothing written: --force overwrites these sprites in hero.spd')

if '--preview' in sys.argv:
    o = Image.new('1', (POSES * 56, ROWS + 8))
    for p, g in enumerate(poses):
        for y, row in enumerate(g):
            for x, v in enumerate(row): o.putpixel((p * 56 + 4 + x, y + 4), v)
    o.resize((o.width * 5, o.height * 5), 0).save(sys.argv[sys.argv.index('--preview') + 1])
