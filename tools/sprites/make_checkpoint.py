#!/usr/bin/env python3
"""Checkpoint as chars: resources/checkpoint_chars.bin

resources/original/hero/spr_checkpoint.bmp (Daniel Remar), 4 frames of 16x16 pixels:
frame 2 = the post, frame 0 = the C over it. 2x2 chars each (top left, top right,
bottom left, bottom right).
"""
import os
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
img = Image.open(os.path.join(ROOT, 'resources', 'original', 'hero', 'spr_checkpoint.bmp')).convert('RGB')
data = b''
for frame in (2, 0):
    for cell in range(4):
        x0, y0 = frame * 16 + cell % 2 * 8, cell // 2 * 8
        data += bytes(sum((img.getpixel((x0 + x, y0 + y))[1] > 128) << (7 - x) for x in range(8)) for y in range(8))
open(os.path.join(ROOT, 'resources', 'checkpoint_chars.bin'), 'wb').write(data)
