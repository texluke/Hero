#!/usr/bin/env python3
"""Pack every level into resources/levels/NAME.compressed.bin

Source of a level = its CharPad project (.ctm, all with the same charset): the
map is the level drawn as a grid of rooms (e.g. 120x75 chars = 3x3 rooms of
40x25), so it is easy to look at. The script cuts the grid into rooms and
writes them one after the other, row by row (room n = 1 + gy*W + gx), which is
what the engine wants (left/right = -/+1, up/down = -/+W).

Output: W, H (rooms), one byte per room with its packed length, then the rooms.
A room is 125 bytes, 1 bit per cell (1 = wall, 0 = empty, first cell in bit 7),
5 bytes per row. Most of them are equal to the byte above, so it is packed as
16 bytes of flags (1 bit per byte, bit 7 first, 1 = different from the byte
above; above the first row there is a row of walls) and the different bytes.
Unpacked by .f_room_ptr (src/main.asm).
Run it after editing a level in CharPad; the .compressed.bin files are kept in
git so the normal build (VS64 / acme) needs nothing else.
Stops if a room uses chars other than empty / wall (they would be lost):
barriers, power-ups and the like are objects placed by the engine.
"""
import os, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
CTM_DIR = os.path.join(ROOT, 'resources', 'src', 'Charset & Map')
OUT_DIR = os.path.join(ROOT, 'resources', 'levels')

# name -> source. ('ctm', file) = CharPad project with the grid map;
# ('bin', file, W, H) = rooms already one after the other (generated test level)
LEVELS = {
    'level_1': ('ctm', os.path.join(CTM_DIR, 'level_1.ctm')),
    'level_2': ('ctm', os.path.join(CTM_DIR, 'level_2.ctm')),
    'level_3': ('ctm', os.path.join(CTM_DIR, 'level_3.ctm')),
    'level_4': ('ctm', os.path.join(CTM_DIR, 'level_4.ctm')),
    'level_5': ('ctm', os.path.join(CTM_DIR, 'level_5.ctm')),
    'level_6': ('ctm', os.path.join(CTM_DIR, 'level_6.ctm')),
    'level_7': ('ctm', os.path.join(CTM_DIR, 'level_7.ctm')),       # bonus level X
}

EMPTY, WALL = 0x3F, 0x40
RW, RH = 40, 25

def read_ctm_map(path):
    """CharPad CTM v7: chars (DA B0), attributes (DA B1), map (DA B2: w, h, 2 bytes per cell)."""
    d = open(path, 'rb').read()
    if d[:3] != b'CTM' or d[3] != 7 or d[12:14] != b'\xda\xb0':
        sys.exit(f'{path}: not a CharPad CTM v7 project')
    n = (d[14] | d[15] << 8) + 1
    m = 16 + n * 8 + 2 + n
    if d[m:m + 2] != b'\xda\xb2':
        sys.exit(f'{path}: map block not found')
    w = d[m + 2] | d[m + 3] << 8
    h = d[m + 4] | d[m + 5] << 8
    cells = d[m + 6:m + 6 + w * h * 2]
    return w, h, [cells[i] | cells[i + 1] << 8 for i in range(0, len(cells), 2)]

def rooms_from_grid(w, h, cells, path):
    if w % RW or h % RH:
        sys.exit(f'{path}: map {w}x{h} is not a grid of {RW}x{RH} rooms')
    gw, gh = w // RW, h // RH
    rooms = []
    for gy in range(gh):
        for gx in range(gw):
            rooms.append([cells[(gy * RH + y) * w + gx * RW + x]
                          for y in range(RH) for x in range(RW)])
    return gw, gh, rooms

ROW = RW // 8          # bytes per row

def pack_room(raw):
    above = b'\xff' * ROW + raw
    new = [raw[i] != above[i] for i in range(len(raw))]
    flags = bytes(sum(1 << (7 - j) for j in range(8) if i + j < len(new) and new[i + j])
                  for i in range(0, len(new), 8))
    return flags + bytes(b for b, n in zip(raw, new) if n)

def pack(name, rooms, gw, gh, src):
    packed = []
    for r, room in enumerate(rooms, 1):
        bad = [(i // RW, i % RW, hex(v)) for i, v in enumerate(room) if v not in (EMPTY, WALL)]
        if bad:
            sys.exit(f'{src}: room {r} uses chars other than empty/wall (row, col, char): {bad[:5]}')
        packed.append(pack_room(bytes(sum(1 << (7 - j) for j in range(8) if room[i + j] == WALL)
                                      for i in range(0, RW * RH, 8))))
    out = bytes([gw, gh]) + bytes(len(p) for p in packed) + b''.join(packed)
    dst = os.path.join(OUT_DIR, name + '.compressed.bin')
    open(dst, 'wb').write(out)
    print(f'{os.path.relpath(dst, ROOT)}: {gw}x{gh} rooms, {len(out)} bytes')

def pack_title():
    """resources/hero_title.bin (exported from title.ctm) -> .rle: pairs of length and char, 0 = end"""
    d = open(os.path.join(ROOT, 'resources', 'hero_title.bin'), 'rb').read()
    out, i = bytearray(), 0
    while i < len(d):
        n = 1
        while i + n < len(d) and n < 255 and d[i + n] == d[i]: n += 1
        out += bytes([n, d[i]]); i += n
    dst = os.path.join(ROOT, 'resources', 'hero_title.rle')
    open(dst, 'wb').write(out + b'\0')
    print(f'{os.path.relpath(dst, ROOT)}: {len(out) + 1} bytes')

def main():
    pack_title()
    for name, src in LEVELS.items():
        if src[0] == 'ctm':
            w, h, cells = read_ctm_map(src[1])
            gw, gh, rooms = rooms_from_grid(w, h, cells, src[1])
        else:
            d = open(src[1], 'rb').read()
            gw, gh = src[2], src[3]
            if len(d) != gw * gh * RW * RH:
                sys.exit(f'{src[1]}: expected {gw}x{gh} rooms')
            rooms = [list(d[i:i + RW * RH]) for i in range(0, len(d), RW * RH)]
        pack(name, rooms, gw, gh, src[1])

if __name__ == '__main__':
    main()
