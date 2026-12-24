#!/usr/bin/env python3
"""Rebuild levels 1-6 and the bonus level X (= 7) from the original game (Daniel Remar, see docs / LEGAL.txt).

Usage: make_from_original.py [--force] [--preview DIR] [LEVEL ...]   (default: all)

Reads resources/original/source/hero.gmd (walls, enemies, barriers, supergun
and start) and writes, for every level N:
  resources/src/Charset & Map/level_N.ctm   the map, to be retouched in CharPad
  src/levels/level_N.asm                    header, start, enemies and objects
Existing .ctm files are overwritten only with --force: it throws away what was
retouched in CharPad! Then run pack_all.py.

An original room is 20x20 blocks, a C64 room 40x25 chars: every block is 2
chars wide, and 5 rows out of 20 are repeated (the same 5 for all the rooms side
by side, or the doors would not match), chosen where the passages are low.
The C64 hero needs 3 free rows (the original one 1 block): the passages still
too low are dug.
"""
import itertools, os, re, struct, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
CTM_DIR = os.path.join(ROOT, 'resources', 'src', 'Charset & Map')
GMD = os.path.join(ROOT, 'resources', 'original', 'source', 'hero.gmd')
RW, RH, B = 40, 25, 20
EMPTY, WALL = 0x3F, 0x40
MAX_ENEMIES = 7             # src/const.asm

# level: width, height (rooms), y of the first row of rooms, start in its room
LEVELS = {1: (3, 3, 0), 2: (4, 4, 0), 3: (5, 5, 0), 4: (6, 6, 0), 5: (8, 8, 320), 6: (4, 1, 0),
          7: (3, 3, 0)}     # 7 = level X
START = {6: (110, 216)}     # others: center of the room (as in the original)
HERO = {1: (160, 150)}      # C64 start position (sprite X, Y) chosen by hand
GENERATOR = {1: (0x3F, 0x62)}   # C64 position in its case, by hand (the sparks need room on the left)
# not in the original: rooms with a heart (full energy), on the floor
HEARTS = {1: (4, 2), 2: (13, 12), 3: (14, 22, 4), 4: (15, 19, 36, 11), 5: (59, 51, 29, 4, 32), 6: (3,), 7: (2, 8)}
# passages on a slant, too low for the C64 hero and not seen by convert(): the wall is
# 2 chars shorter. level: (room, row, first column)
DIG = {4: ((16, 15, 16),), 5: ((2, 16, 36), (32, 7, 10))}
# not in the original: room of the map bonus, away from the way to the generator but open from the start
MAPS = {4: (29,), 5: (55,)}
BLOCKS = {'block': (1, 1), 'blockbig': (4, 4), 'blockhuge': (6, 6), 'blockmed': (2, 2),
          'blocktall': (1, 4), 'blocktall2': (3, 6), 'blocktall3': (1, 10),
          'blockwide': (4, 1), 'blockwide2': (6, 3), 'blockwide3': (10, 1)}   # (obj_black is only drawn, not solid)
# original object: center of the sprite from its position, C64 sprite, expanded, solid part of the C64 sprite (x0, y0, x1, y1)
BOSS = {1: ('spawner_s', 3), 2: ('hunter_s', 13), 3: ('annihilator_s', 3),    # its death opens the doors: (object, room),
        4: ('annihilator_s', 22), 5: ('annihilator_s', 13),                    # boss=1 in the original
        7: ('annihilator_s', 9)}
GATE_BOSS = {7: ('annihilator_s', 3)}   # its death opens the exit, closed by a wall (pseudoboss=1 in the original)
# too many enemies for a room: how many of a kind are kept, evenly spaced. (level, room): {object: number}
KEEP = {(7, 6): {'summoner': 4}}
ENEMIES = {'generator_s': (0, 0, 'generator', 1, (4, 2, 43, 39)),
           'spawner_s': (0, 4, 'summoner', 1, (10, 18, 40, 41)),
           'hunter_s': (0, 0, 'hunter_inactive', 0, (2, 0, 21, 20)),
           'crusher_s': (0, 0, 'crusher_inactive', 0, (4, 3, 19, 18)),
           'reaver_s': (0, 0, 'reaver_inactive', 0, (3, 3, 20, 18)),
           'drone_s': (0, 0, 'drone_inactive', 0, (4, 3, 19, 18)),
           'annihilator_s': (0, 0, 'annihilator_inactive', 1, (8, 4, 39, 35))}

# ---------- Game Maker 5.3 file ----------
D = open(GMD, 'rb').read()
def i32(p): return struct.unpack_from('<i', D, p)[0]

def object_names():
    names = {}
    for m in re.finditer(rb'obj_[A-Za-z0-9_]+', D):     # resource tree: 3, 1, index, length, name
        p = m.start(); n = i32(p - 4)
        if 4 < n < 40 and i32(p - 16) == 3 and i32(p - 12) == 1:
            names[i32(p - 8)] = D[p + 4:p + n].decode('latin1')
    return names

def instances(level):
    name = b'rom_levelx' if level == 7 else b'rom_level%d' % level
    p = D.find(struct.pack('<i', len(name)) + name + struct.pack('<i', 520))
    for q in range(p + 14, p + 4000):                   # list: count, then x y object id code locked
        n, r, out = i32(q), q + 4, []
        if not 5 < n < 6000: continue
        for _ in range(n):
            x, y, o, i, c = struct.unpack_from('<5i', D, r)
            if not (-1000 <= x < 6000 and -1000 <= y < 6000 and 0 <= o < 400 and 100000 <= i < 2000000 and 0 <= c < 3000): break
            out.append((x, y, o)); r += 24 + c
        else: return out
    sys.exit(f'level {level}: instances not found')

# ---------- walls ----------
def runs(col):
    """(first, last) of the free runs of a column"""
    out, a = [], None
    for i, v in enumerate(col + [1]):
        if not v and a is None: a = i
        if v and a is not None: out.append((a, i - 1)); a = None
    return out

def is_passage(g, a, b, c):
    """a free run that joins its left and right sides (not a notch of the wall)"""
    W = len(g[0])
    return b > a or (0 < c < W - 1 and not g[a][c - 1] and not g[a][c + 1])

def convert(g, w, h):
    W = w * B
    out, rowmap = [], []
    for ry in range(h):
        masks = {}
        for c in range(W):
            for a, b in runs([g[ry * B + r][c] for r in range(B)]):
                if b - a <= 1 and is_passage([g[ry * B + r] for r in range(B)], a, b, c):
                    m = sum(1 << r for r in range(a, b + 1)); masks[m] = masks.get(m, 0) + 1
        def cost(rows):
            m = sum(1 << r for r in rows)
            near = sum(1 for a, b in zip(rows, rows[1:]) if b - a < 3)
            return sum(n for k, n in masks.items() if not k & m) + near * .5
        best = min(itertools.combinations(range(1, B - 1), RH - B), key=cost)
        for r in range(B):
            for _ in range(2 if r in best else 1):
                out.append([v for v in g[ry * B + r] for _ in (0, 1)]); rowmap.append(ry * B + r)
    H, CW = h * RH, w * RW
    # dig the passages lower than 3 rows
    dug = 0
    for c in range(CW):
        for a, b in runs([out[r][c] for r in range(H)]):
            if b - a >= 2 or not is_passage(g, rowmap[a], rowmap[b], c // 2): continue
            while b - a < 2:
                down = b + 1 < H - 1 and (b + 2 >= H or out[b + 2][c])
                up = a - 1 > 0 and out[a - 2][c]
                if down or not up: b += 1
                else: a -= 1
                r = b if down or not up else a
                if out[r][c]: out[r][c] = 0; dug += 1
    # outer walls closed (the exits are opened later, in build)
    for r in range(H): out[r][0] = out[r][CW - 1] = 1
    for c in range(CW): out[0][c] = out[H - 1][c] = 1
    # doors: the hero enters 2 columns / 3 rows into the next room, they must be free
    for x in range(RW, CW, RW):
        for r in range(H):
            if any(out[r][x + i] for i in (-2, -1, 0, 1)): out[r][x - 1] = out[r][x] = 1
    for y in range(RH, H, RH):
        for c in range(CW):
            if not out[y - 1][c] or not out[y][c]:
                if any(out[y + i][c] for i in range(-3, 3)): out[y - 1][c] = out[y][c] = 1
    return out, rowmap, dug

def reach(o, start):
    """cells touched by a 2x3 hero from start (row, column)"""
    H, W = len(o), len(o[0])
    free = lambda r, c: 0 <= r <= H - 3 and 0 <= c <= W - 2 and not any(o[r + i][c + j] for i in range(3) for j in (0, 1))
    seen, todo = {start}, [start]
    while todo:
        r, c = todo.pop()
        for n in ((r + 1, c), (r - 1, c), (r, c + 1), (r, c - 1)):
            if n not in seen and free(*n): seen.add(n); todo.append(n)
    return seen

# ---------- one level ----------
def build(level, names):
    w, h, oy = LEVELS[level]
    g = [[0] * (w * B) for _ in range(h * B)]
    inst = [(x, y - oy, names.get(o, '')) for x, y, o in instances(level)]
    for x, y, n in inst:
        bw, bh = BLOCKS.get(n, (0, 0))
        for r in range(y // 16, y // 16 + bh):
            for c in range(x // 16, x // 16 + bw):
                if 0 <= r < h * B and 0 <= c < w * B: g[r][c] = 1
    out, rowmap, dug = convert(g, w, h)
    gates = [(r // RH * w + c // RW + 1, 'gate', r % RH, c % RW, 1) for x, y, n in inst if n == 'goal' and level in GATE_BOSS
             for r in range(h * RH) for c in range(w * RW)
             if rowmap[r] == y // 16 and c // 2 == x // 16 and (r in (0, h * RH - 1) or c in (0, w * RW - 1))]
    for k, r, c in DIG.get(level, ()):
        for i in (0, 1): out[(k - 1) // w * RH + r][(k - 1) % w * RW + c + i] = 0
    # exits: openings in the outer wall
    for x, y, n in inst:
        if n != 'goal': continue
        for r in range(h * RH):
            for c in range(w * RW):
                if rowmap[r] == y // 16 and c // 2 == x // 16 and (r in (0, h * RH - 1) or c in (0, w * RW - 1)): out[r][c] = 0
    first = {}
    for r, v in enumerate(rowmap): first.setdefault(v, r)
    ypix = lambda y: first[min(max(int(y // 16), 0), h * B - 1)] * 8 + y % 16 / 2    # original y -> C64 y

    # start: the hero covers columns +1, +2 and 3 rows from (x - 24) / 8, (y - 50) / 8
    sx, sy = next((x, y) for x, y, n in inst if n == 'sabot')
    room = sy // 320 * w + sx // 320 + 1
    rx, ry = sx // 320, sy // 320
    ox, o_y = START.get(level, (160, 160))
    want = (ypix(sy + o_y) - ry * 200, ox)
    spots = []
    for r in range(1, RH - 4):
        for c in range(1, RW - 4):
            if not any(out[ry * RH + r + i][rx * RW + c + j] for i in range(3) for j in (0, 1)):
                spots.append((abs(r * 8 + 12 - want[0]) + abs(c * 8 + 8 - want[1]), r, c))
    _, r, c = min(spots)
    hero_x, hero_y = 24 + (c - 1) * 8, 50 + r * 8
    hero_x, hero_y = HERO.get(level, (hero_x, hero_y))
    seen = reach(out, (ry * RH + r, rx * RW + c))
    touched = {(a + i, b + j) for a, b in seen for i in range(3) for j in (0, 1)}

    # enemies
    rooms, moved = {}, []
    for x, y, n in inst:
        if n not in ENEMIES or not (0 <= x < w * 320 and 0 <= y < h * 320): continue
        ox, o_y, spr, exp, (x0, y0, x1, y1) = ENEMIES[n]
        ex, ey = x // 320, y // 320
        cx, cy = x + ox - ex * 320, ypix(y + o_y) - ey * 200
        px, py = round(cx - (x0 + x1) / 2), round(cy - (y0 + y1) / 2)
        def ok(px, py):
            cells = [(ey * RH + r, ex * RW + c) for r in range((py + y0) // 8, (py + y1) // 8 + 1)
                     for c in range((px + x0) // 8, (px + x1) // 8 + 1)]
            return px + x0 >= 8 and py + y0 >= 8 and px + x1 < 312 and py + y1 < 192 and all(not out[a][b] for a, b in cells) \
                and any(cell in touched for cell in cells)
        pos = (px, py)
        reach_ = 160 if n == 'annihilator_s' else 48    # big: farther, if there is no space
        if n != 'generator_s':      # (the generator lives inside its case)
            found = [(dx * dx + dy * dy, dx, dy) for dx in range(-reach_, reach_ + 1, 2) for dy in range(-reach_, reach_ + 1, 2) if ok(px + dx, py + dy)]
            if not found: print(f'  room {ey * w + ex + 1}: no space for {spr}, left out'); continue
            _, dx, dy = min(found); pos = (px + dx, py + dy)
        sx_, sy_ = pos[0] + 24, pos[1] + 50
        if n == 'generator_s': sx_, sy_ = GENERATOR.get(level, (sx_, sy_))
        rooms.setdefault(ey * w + ex + 1, []).append((spr, sx_, sy_, exp, 1 if BOSS.get(level) == (n, ey * w + ex + 1) else 2 if GATE_BOSS.get(level) == (n, ey * w + ex + 1) else 0))
    order = ['generator', 'summoner', 'annihilator_inactive', 'hunter_inactive', 'crusher_inactive', 'reaver_inactive', 'drone_inactive']
    for k, e in rooms.items():
        e.sort(key=lambda t: (not t[4], order.index(t[0])))         # generator first: last slot (see "Problemi noti")
        for kind, m in KEEP.get((level, k), {}).items():
            same = sorted((t for t in e if t[0] == kind), key=lambda t: t[1])
            kept = [same[round(i * (len(same) - 1) / (m - 1))] for i in range(m)]
            e[:] = [t for t in e if t[0] != kind or t in kept]
        if len(e) > MAX_ENEMIES:
            print(f'  room {k}: {len(e)} enemies, {MAX_ENEMIES} kept'); del e[MAX_ENEMIES:]
    # objects put on the screen by the engine: (room, char, row, column, height)
    objects = gates
    for x, y, n in inst:
        if n not in ('barrier_s', 'door_s', 'supergun') or not (0 <= x < w * 320 and 0 <= y < h * 320): continue
        ex, ey = x // 320, y // 320
        free = lambda r, c: 0 <= r < RH and not out[ey * RH + r][ex * RW + c]
        if n != 'supergun':         # from wall to wall
            c, r = x % 320 // 8 + 1, first[y // 16] - ey * RH
            for i in range(1, 4 if n == 'barrier_s' else 2):     # 4 (2) blocks high, the first ones may be in the wall
                if not free(r, c): r = first[y // 16 + i] - ey * RH
            if not free(r, c): sys.exit(f'room {ey * w + ex + 1}: {n} inside a wall')
            a = b = r
            while free(a - 1, c): a -= 1
            while free(b + 1, c): b += 1
            obj = (n[:-2], a, c, b - a + 1)
        else:
            c, r = (x % 320 + 8) // 8 - (x % 16 != 0), first[(y + 8) // 16] - ey * RH
            obj = ('powerup', r, c, 1)
            if (ey * RH + r, ex * RW + c) not in touched: print(f'  room {ey * w + ex + 1}: supergun not reachable')
        objects.append((ey * w + ex + 1,) + obj)
        for spr, px, py, exp, _ in rooms.get(ey * w + ex + 1, []):
            k = 2 if exp else 1
            if px - 24 < obj[2] * 8 + 8 and px - 24 + 24 * k > obj[2] * 8 and py - 50 < (obj[1] + obj[3]) * 8 and py - 50 + 21 * k > obj[1] * 8:
                print(f'  room {ey * w + ex + 1}: {spr} over {obj[0]}')
    for x, y, n in inst:            # the boss: nearest free place, 6 columns x 8 rows
        if n != 'tetron': continue
        ex, ey = x // 320, y // 320
        want = (ypix(y) - ey * 200 - 31, x % 320 - 24)
        _, r, c = min((abs(r * 8 - want[0]) + abs(c * 8 - want[1]), r, c) for r in range(1, RH - 9) for c in range(1, RW - 7)
                      if not any(out[ey * RH + r + i][ex * RW + c + j] for i in range(8) for j in range(6)))
        objects.append((ey * w + ex + 1, 'obj_tetron', r, c, 1))
    for x, y, n in inst:            # checkpoints: a post of 2x2 chars on the floor, the C 3 rows above it
        if n != 'checkpoint' or not (0 <= x < w * 320 and 0 <= y < h * 320): continue
        ex, ey = x // 320, y // 320
        k, r, c = ey * w + ex + 1, first[y // 16] - ey * RH, x % 320 // 8
        free = lambda r: 0 <= r < RH and not (out[ey * RH + r][ex * RW + c] or out[ey * RH + r][ex * RW + c + 1])
        while not free(r): r -= 1
        while free(r + 1): r += 1
        r -= 1
        if not all(free(r + i) for i in (-3, -2, 0, 1)): print(f'  room {k}: checkpoint inside a wall')
        if (ey * RH + r, ex * RW + c) not in touched: print(f'  room {k}: checkpoint not reachable')
        objects.append((k, 'obj_checkpoint', r, c, 1))
    for item, k in [('heart', k) for k in HEARTS.get(level, ())] + [('map_item', k) for k in MAPS.get(level, ())]:
        ey, ex = (k - 1) // w * RH, (k - 1) % w * RW
        taken = {(r + i, c) for kk, _, r, c, size in objects if kk == k for i in range(size)}
        taken |= {(r + i, c + j) for kk, n, r, c, size in objects if kk == k and n == 'obj_checkpoint'
                  for i in range(-3, 2) for j in range(-1, 3)}
        for spr, px, py, exp, _ in rooms.get(k, []):   # not beside an enemy that does not move
            if spr in ('summoner', 'generator'):
                taken |= {(r, c) for r in range((py - 50) // 8 - 3, (py - 50) // 8 + 9) for c in range((px - 24) // 8 - 4, (px - 24) // 8 + 10)}
        _, r, c = min((abs(c - 19.5) + (RH - r) * .5, r, c) for r in range(3, RH - 1) for c in range(4, RW - 4)
                      if (ey + r, ex + c) in touched and out[ey + r + 1][ex + c] and out[ey + r + 1][ex + c - 1] and out[ey + r + 1][ex + c + 1]
                      and not out[ey + r][ex + c - 1] and not out[ey + r][ex + c + 1] and (r, c) not in taken)
        objects.append((k, item, r, c, 1))
    # check: every wide place of the original must be reachable
    lost = {}
    for r in range(h * B - 1):
        for c in range(w * B - 1):
            if not (g[r][c] or g[r + 1][c] or g[r][c + 1] or g[r + 1][c + 1]) and \
               not any((first[r] + i, c * 2 + j) in touched for i in range(2) for j in range(4)):
                k = r // B * w + c // B + 1; lost[k] = lost.get(k, 0) + 1
    print(f'level {level}: {w}x{h}, start room {room} at {hero_x},{hero_y}; {dug} cells dug; '
          f'{sum(map(len, rooms.values()))} enemies in {len(rooms)} rooms; not reachable (blocks per room): {lost or "none"}')
    return w, h, out, g, room, hero_x, hero_y, rooms, sorted(objects)

def write_ctm(level, w, h, out, force):
    dst = os.path.join(CTM_DIR, f'level_{level}.ctm')
    if os.path.exists(dst) and not force: sys.exit(f'{dst} exists: use --force to overwrite it')
    t = open(os.path.join(CTM_DIR, 'level_1.ctm'), 'rb').read()     # same charset and attributes
    n = (t[14] | t[15] << 8) + 1
    m = 16 + n * 8 + 2 + n
    assert t[m:m + 2] == b'\xda\xb2'
    cells = b''.join(bytes([WALL if v else EMPTY, 0]) for row in out for v in row)
    open(dst, 'wb').write(t[:m + 2] + struct.pack('<HH', w * RW, h * RH) + cells)

def write_asm(level, w, h, room, hx, hy, rooms, objects):
    n = f'level_{level}'
    dst = os.path.join(ROOT, 'src', 'levels', n + '.asm')
    s = ''
    if level == 1:              # keep the description of the format on top of level_1.asm
        old = open(dst).read()
        s = old[:old.index('; Level 1')]
    s += f'''; Level {level} (format: see level_1.asm): CharPad project {n}.ctm
; (map = grid of {w}x{h} rooms), packed by tools/levels/pack_all.py.
; Rooms and enemies from the original game, converted by
; tools/levels/make_from_original.py.
    !bin "../resources/levels/{n}.compressed.bin", 2         ; width, height (from CharPad)
    !word {n}_enemies - {n}   ; relative to the level start
    !byte {room:<4}              ; start room
    !byte <{hx}, >{hx}, {hy}   ; start position of the hero: X, MSB, Y
    !word {n}_objects - {n}
    !bin "../resources/levels/{n}.compressed.bin", , 2       ; rooms

{n}_enemies
    ;       SPRITE                X       Y       MSB      STRETCHED
'''
    for k in sorted(rooms):
        s += f'    !byte ${k:02X},      ${len(rooms[k]):02X}                ; room {k}\n'
        for spr, x, y, e, boss in rooms[k]:
            s += f'        !byte   {spr + ",":<21} ${x & 255:02X},    ${y:02X},    ${x >> 8:02X},     ${e | (0, 0x80, 0x40)[boss]:02X}{("", "   ; boss", "   ; opens the exit")[boss]}\n'
    s += '    !byte $FF               ; end of table\n'
    s += f'\n{n}_objects\n    ;       ROOM   CHAR            ROW  COLUMN  HEIGHT\n'
    for k, char, r, c, size in objects:
        s += f'    !byte   {str(k) + ",":<6} {char + ",":<15} {str(r) + ",":<4} {str(c) + ",":<7} {size}\n'
    s += '    !byte $FF               ; end of table\n'
    open(dst, 'w').write(s)

def preview(d, level, w, h, out, g):
    from PIL import Image, ImageDraw
    a = Image.new('L', (w * RW, h * RH)); a.putdata([255 * v for r in out for v in r])
    b = Image.new('L', (w * B, h * B)); b.putdata([255 * v for r in g for v in r])
    k = 4 if w < 7 else 3
    im = Image.new('RGB', (w * RW * k * 2 + 20, h * RH * k), (90, 0, 0))
    im.paste(b.resize((w * RW * k, h * RH * k), 0), (0, 0)); im.paste(a.resize((w * RW * k, h * RH * k), 0), (w * RW * k + 20, 0))
    im.save(os.path.join(d, f'level_{level}.png'))

def main():
    args = sys.argv[1:]
    force = '--force' in args
    pdir = args[args.index('--preview') + 1] if '--preview' in args else None
    levels = [int(a) for a in args if a.isdigit()] or sorted(LEVELS)
    names = object_names()
    for l in levels:
        w, h, out, g, room, hx, hy, rooms, objects = build(l, names)
        if pdir: preview(pdir, l, w, h, out, g)
        write_ctm(l, w, h, out, force)
        write_asm(l, w, h, room, hx, hy, rooms, objects)

if __name__ == '__main__':
    main()
