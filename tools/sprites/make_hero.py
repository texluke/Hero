#!/usr/bin/env python3
"""The hero from the original sprite (Daniel Remar): sprites $00 (left) and $01 (right)

Usage: make_hero.py [--force]

resources/original/hero/spr_hero.bmp: 18 frames of 12x16 pixels; the first two are the
hero facing left and right. They go at HERO_X, HERO_Y inside the C64 sprite: the solid
part (HERO_BOX_xx in src/hero.asm) is the one of the original, columns 2-9 of the frame.
--force writes them in hero.spd, OVER what was drawn there, and makes the binaries.
"""
import os, sys
from PIL import Image
import pack_sprites

SRC = os.path.join(pack_sprites.ROOT, 'resources', 'original', 'hero', 'spr_hero.bmp')
W, H, HERO_X, HERO_Y = 12, 16, 6, 3

img = Image.open(SRC).convert('RGB')
head, sprites, rest = pack_sprites.read()
for n in (0, 1):
    rows = [0] * 21
    for y in range(H):
        for x in range(W):
            if img.getpixel((n * W + x, y))[1] > 128: rows[HERO_Y + y] |= 1 << (23 - HERO_X - x)
    print('\n'.join(f'{r:024b}'.replace('0', '.').replace('1', '#') for r in rows))
    sprites[n] = b''.join(r.to_bytes(3, 'big') for r in rows) + sprites[n][63:]
if '--force' in sys.argv:
    pack_sprites.write(head, sprites, rest)
    pack_sprites.pack()
