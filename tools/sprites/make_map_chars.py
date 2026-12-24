#!/usr/bin/env python3
"""Chars of the map bonus and of the wall on the exit: resources/map_chars.bin (MAP_CHARS in src/const.asm)

The map to take, and the marks of generator and boss on the map (F1). The other
marks are the chars of the objects themselves.
"""
import os

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
CHARS = [
    # the map to take: a folded sheet with a cross
    """
    ##....##
    #.####.#
    #.#..#.#
    #..##..#
    #..##..#
    #.#..#.#
    ##.##..#
    ..#..###
    """,
    # generator: the sphere
    """
    ..####..
    .#..###.
    ##..####
    ########
    ########
    ######.#
    .####.#.
    ..####..
    """,
    # boss: a skull
    """
    .######.
    ########
    #..##..#
    #..##..#
    ########
    .##..##.
    .######.
    .#.##.#.
    """,
    # gate: the cracked wall on the exit of the bonus level
    """
    ###.####
    ##.#####
    ###..###
    .####.##
    ##.##..#
    ###.####
    #####.##
    ####.###
    """,
]
data = b''
for c in CHARS:
    rows = c.split()
    assert len(rows) == 8 and all(len(r) == 8 for r in rows)
    data += bytes(int(r.replace('.', '0').replace('#', '1'), 2) for r in rows)
open(os.path.join(ROOT, 'resources', 'map_chars.bin'), 'wb').write(data)
