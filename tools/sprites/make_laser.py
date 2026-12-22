#!/usr/bin/env python3
"""Tetron's laser as chars: resources/laser_chars.bin

resources/original/hero/spr_laser.bmp (Daniel Remar): 8 directions of 18x18 pixels,
anticlockwise from the right. Output: 16x16 pixels (one less on every side) = 2x2
chars each (top left, top right, bottom left, bottom right), clockwise from the
right, as the angles of the engine.
"""
import os
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
img = Image.open(os.path.join(ROOT, 'resources', 'original', 'hero', 'spr_laser.bmp')).convert('RGB')
data = b''
for k in range(8):
    left = (8 - k) % 8 * 18 + 1
    for cell in range(4):
        x0, y0 = left + cell % 2 * 8, 1 + cell // 2 * 8
        data += bytes(sum((img.getpixel((x0 + x, y0 + y))[1] > 128) << (7 - x) for x in range(8)) for y in range(8))
open(os.path.join(ROOT, 'resources', 'laser_chars.bin'), 'wb').write(data)
