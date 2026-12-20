#!/usr/bin/env python3
"""Pack every level of resources/levels/: NAME.bin -> NAME.compressed.bin

NAME.bin is the CharPad export of the level (rooms of 40x25 chars one after the
other, row by row). Packed: 1 bit per cell, 1 = wall, 0 = empty, 8 cells per
byte with the first cell in bit 7, 125 bytes per room.
Run it after editing a level in CharPad; the .compressed.bin files are kept in
git so the normal build (VS64 / acme) needs nothing else.

Stops if a room uses chars other than empty / wall (they would be lost):
barriers, power-ups and the like are objects placed by the engine.
"""
import glob, os, sys

WALL = 0x40
EMPTY = {0x3F, 0x10}   # $10 = empty in the CharPad project, $3F in the charset
ROOM = 1000

def pack(src):
    d = open(src, 'rb').read()
    if len(d) % ROOM:
        sys.exit(f'{src}: {len(d)} bytes, not a multiple of {ROOM}')
    bad = sorted({b for b in d if b != WALL and b not in EMPTY})
    if bad:
        where = [(i // ROOM + 1, i % ROOM // 40, i % 40)
                 for i, b in enumerate(d) if b in bad][:5]
        sys.exit(f'{src}: chars other than empty/wall: {[hex(b) for b in bad]} '
                 f'(room, row, col: {where})')
    out = bytes(sum(1 << (7 - j) for j in range(8) if d[i + j] == WALL)
                for i in range(0, len(d), 8))
    dst = src[:-4] + '.compressed.bin'
    open(dst, 'wb').write(out)
    print(f'{dst}: {len(d) // ROOM} rooms, {len(out)} bytes')

def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
    files = sorted(f for f in glob.glob(os.path.join(root, 'resources', 'levels', '*.bin'))
                   if not f.endswith('.compressed.bin'))
    for f in files:
        pack(os.path.normpath(f))

if __name__ == '__main__':
    main()
