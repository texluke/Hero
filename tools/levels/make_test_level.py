#!/usr/bin/env python3
"""Generate a W x H test level (rooms of 40x25 chars, row by row) to try the
generic level loader. Original layout, not a level of the original game.

Usage: make_test_level.py OUT.bin   (e.g. resources/levels/level_2_test.bin) [W H [SEED]]
Every room: 1-char border, doors where it connects to a neighbour (rows 10-14
on the sides, columns 17-22 top/bottom), a free cross corridor joining the
doors (rows 8-16, columns 14-25) and the four corners filled with a pattern.
"""
import random, sys

EMPTY, WALL = 0x3F, 0x40
COLS, ROWS = 40, 25
DOOR_ROWS = range(10, 15)
DOOR_COLS = range(17, 23)
CORR_ROWS = range(8, 17)
CORR_COLS = range(14, 26)

def connections(w, h, rnd):
    """Spanning tree (random DFS) plus a few extra links: every room reachable."""
    seen, links, stack = {(0, 0)}, set(), [(0, 0)]
    while stack:
        x, y = stack[-1]
        nb = [(x+dx, y+dy) for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))
              if 0 <= x+dx < w and 0 <= y+dy < h and (x+dx, y+dy) not in seen]
        if not nb:
            stack.pop(); continue
        n = rnd.choice(nb); seen.add(n); stack.append(n)
        links.add(frozenset(((x, y), n)))
    for _ in range(max(1, w*h//4)):
        x, y = rnd.randrange(w), rnd.randrange(h)
        dx, dy = rnd.choice(((1,0),(0,1)))
        if x+dx < w and y+dy < h:
            links.add(frozenset(((x, y), (x+dx, y+dy))))
    return links

def free(r, c):
    return r in CORR_ROWS or c in CORR_COLS

def fill_corner(g, r0, r1, c0, c1, style, rnd):
    if style == 'mass':          # rock attached to the outer walls
        for r in range(r0, r1):
            for c in range(c0, c1):
                dr = min(r - r0, r1 - 1 - r); dc = min(c - c0, c1 - 1 - c)
                if rnd.random() < 0.85 - 0.12*min(dr, dc):
                    g[r][c] = WALL
    elif style == 'pillars':
        for r in range(r0 + 1, r1 - 1, 3):
            for c in range(c0 + 1, c1 - 1, 4):
                for rr in (r, r+1):
                    for cc in (c, c+1):
                        if rr < r1 and cc < c1: g[rr][cc] = WALL
    elif style == 'ledges':
        for r in range(r0 + 1, r1, 3):
            a = c0 + rnd.randrange(0, 4); b = c1 - rnd.randrange(0, 4)
            for c in range(a, b): g[r][c] = WALL
    elif style == 'box':         # little room with an opening
        for r in range(r0 + 1, r1 - 1):
            for c in range(c0 + 1, c1 - 1):
                if r in (r0 + 1, r1 - 2) or c in (c0 + 1, c1 - 2):
                    g[r][c] = WALL
        g[(r0 + r1)//2][c1 - 2 if c0 < 20 else c0 + 1] = EMPTY

def room(x, y, w, h, links, rnd):
    g = [[EMPTY]*COLS for _ in range(ROWS)]
    for r in range(ROWS):
        for c in range(COLS):
            if r in (0, ROWS-1) or c in (0, COLS-1): g[r][c] = WALL
    def linked(n): return frozenset(((x, y), n)) in links
    if linked((x-1, y)):
        for r in DOOR_ROWS: g[r][0] = EMPTY
    if linked((x+1, y)):
        for r in DOOR_ROWS: g[r][COLS-1] = EMPTY
    if linked((x, y-1)):
        for c in DOOR_COLS: g[0][c] = EMPTY
    if linked((x, y+1)):
        for c in DOOR_COLS: g[ROWS-1][c] = EMPTY
    styles = ['mass', 'pillars', 'ledges', 'box', 'mass', 'empty']
    for r0, r1 in ((1, CORR_ROWS.start), (CORR_ROWS.stop, ROWS-1)):
        for c0, c1 in ((1, CORR_COLS.start), (CORR_COLS.stop, COLS-1)):
            fill_corner(g, r0, r1, c0, c1, rnd.choice(styles), rnd)
    # the corridor stays free (doors to doors)
    for r in range(1, ROWS-1):
        for c in range(1, COLS-1):
            if free(r, c): g[r][c] = EMPTY
    return bytes(v for row in g for v in row)

def main():
    out = sys.argv[1]
    w = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    h = int(sys.argv[3]) if len(sys.argv) > 3 else 4
    rnd = random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 2)
    links = connections(w, h, rnd)
    data = b''.join(room(x, y, w, h, links, rnd) for y in range(h) for x in range(w))
    open(out, 'wb').write(data)
    print(f'{out}: {w}x{h} rooms, {len(data)} bytes, {len(links)} links')

if __name__ == '__main__':
    main()
