#!/usr/bin/env python3
"""SpritePad project -> binaries of the build

Usage: pack_sprites.py       (after every change made in SpritePad)

resources/src/Sprite/hero.spd is the source of all the sprites:
  $00-$1F  resources/sprites.bin  ($2000, sprite pointer = $80 + number)
  $20-$37  resources/tetron.bin   (4 poses x 6 sprites, row by row)

SpritePad 1 file: "SPD", version, sprites - 1, animations - 1, 3 colours, then
64 bytes for each sprite (the last one: colour, bit 7 = multicolour), animations.
"""
import os

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SPD = os.path.join(ROOT, 'resources', 'src', 'Sprite', 'hero.spd')
HEAD, GAME, TETRON = 9, 0x20, 24

def read():
    """-> header, list of sprites (64 bytes), rest of the file"""
    d = open(SPD, 'rb').read()
    if d[:4] != b'SPD\x01': raise SystemExit(f'{SPD}: not a SpritePad 1 file (save it in the same format)')
    end = HEAD + (d[4] + 1) * 64
    return d[:HEAD], [d[i:i + 64] for i in range(HEAD, end, 64)], d[end:]

def write(head, sprites, rest):
    open(SPD, 'wb').write(head[:4] + bytes([len(sprites) - 1]) + head[5:] + b''.join(sprites) + rest)

def pack():
    sprites = read()[1]
    if len(sprites) < GAME + TETRON: raise SystemExit(f'{SPD}: {len(sprites)} sprites, {GAME + TETRON} needed')
    for name, part in (('sprites.bin', sprites[:GAME]), ('tetron.bin', sprites[GAME:GAME + TETRON])):
        open(os.path.join(ROOT, 'resources', name), 'wb').write(b''.join(part))
        print(f'resources/{name}: {len(part)} sprites')

if __name__ == '__main__': pack()
