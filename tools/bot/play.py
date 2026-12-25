#!/usr/bin/env python3
"""Automatic player: plays Hero in VICE (PAL) to check that every level can be
crossed, and how comfortably.

The game code is NOT changed: the bot builds the normal Hero.prg (plus the
symbol list), drives the joystick by writing CIA port A ($DC00, all outputs:
what the game reads there is what the joystick would pull low) and reads the
game state from memory after every frame (checkpoint on game_irq_end).
Invulnerability = the game's own cheat RGIOSA (cheat_safe = 1).

Strategy, every level:
  - whole-level map from the CharPad project (walls) + objects of the level
    table (barrier / door / gate solid until opened); the room where the hero
    is comes from the live screen and char_attr;
  - path search on hero positions (1 column x 3 rows, the hero box when aligned)
    to any opening in the outer border of the level;
  - no path: the barrier needs the generator, the doors the boss, the gate the
    boss with bit 6: go to its room, line up on its row and shoot.
Report: frames, rooms, wall bumps, narrow passages (1 column: the hero has to
be pixel-perfect), screenshots of every new room.

usage: play.py [--level N] [--levels N] [--out DIR] [--max-frames N] [--port P] [--watch]
"""
import os, sys, re, argparse, subprocess, collections, time, json

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools', 'levels'))
from vice import Vice, save_png
from pack_all import read_ctm_map, LEVELS

RW, RH = 40, 25
UP, DOWN, LEFT, RIGHT, FIRE = 1, 2, 4, 8, 16
ATTR_SOLID_HERO = 0x02
SPRITE_KILLED = 0x1B
GENERATOR = 0x12
GENERATOR_2 = 0x1C
STATE_TITLE, STATE_PLAYING, STATE_MAP = 0, 1, 2


def sign(v):
    return (v > 0) - (v < 0)


# ---------------------------------------------------------------- build ----
def build(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    prg = os.path.join(out_dir, 'hero.prg')
    syms = os.path.join(out_dir, 'hero.sym')
    # the public build (as tools/make_release.sh): no debug keys and no room number,
    # whose digits would replace two wall chars in the top left corner
    subprocess.check_call(['acme', '-DRELEASE=1', '-f', 'cbm', '--cpu', '6510', '-I', '..', '-I', '.',
                           '-l', syms, '-o', prg, '../src/main.asm'],
                          cwd=os.path.join(ROOT, 'build'))
    table = {}
    for line in open(syms):
        m = re.match(r'\s*([\w.]+)\s*=\s*\$([0-9a-fA-F]+)', line)
        if m:
            table[m.group(1)] = int(m.group(2), 16)
    return prg, table


# --------------------------------------------------------------- levels ----
def const_values():
    vals = {}
    for f in ('const.asm',):
        for line in open(os.path.join(ROOT, 'src', f)):
            m = re.match(r'\s*(\w+)\s*=\s*\$([0-9A-Fa-f]+)', line)
            if m:
                vals[m.group(1)] = int(m.group(2), 16)
    return vals


class Level:
    """Walls of the whole level + the objects and enemies of its table."""

    def __init__(self, n):
        self.n = n
        w, h, cells = read_ctm_map(LEVELS['level_%d' % n][1])
        self.cw, self.ch = w, h                     # chars
        self.W, self.H = w // RW, h // RH           # rooms
        self.solid = bytearray(1 if c == 0x40 else 0 for c in cells)
        self.objects, self.enemies = [], []
        src = open(os.path.join(ROOT, 'src', 'levels', 'level_%d.asm' % n)).read()
        cv = const_values()
        # objects: ROOM CHAR ROW COLUMN HEIGHT
        part = src.split('\nlevel_%d_objects' % n, 1)[1]
        for m in re.finditer(r'!byte\s+(\d+),\s*(\w+),\s*(\d+),\s*(\d+),\s*(\d+)', part):
            room, ch, row, col, hgt = m.groups()
            self.objects.append((int(room), ch, int(row), int(col), int(hgt)))
        # enemies: room, count, then SPRITE X Y MSB STRETCHED
        part = src.split('\nlevel_%d_enemies' % n, 1)[1].split('\nlevel_%d_objects' % n)[0]
        room = None
        for line in part.splitlines():
            m = re.match(r'\s*!byte\s+\$([0-9A-F]+),\s*\$([0-9A-F]+)\s*;\s*room', line)
            if m:
                room, idx = int(m.group(1), 16), 0
                continue
            m = re.match(r'\s*!byte\s+(\w+),\s*\$([0-9A-F]+),\s*\$([0-9A-F]+),\s*\$([0-9A-F]+),\s*\$([0-9A-F]+)', line)
            if m and room is not None:
                spr, x, y, msb, st = m.groups()
                self.enemies.append(dict(room=room, index=idx, sprite=spr, x=int(x, 16) + 256 * int(msb, 16),
                                         y=int(y, 16), stretched=int(st, 16)))
                idx += 1
        self.base_solid = bytearray(self.solid)
        self.known = {}             # room -> (screen, solid) as last seen

    def room_origin(self, room):
        return ((room - 1) % self.W) * RW, ((room - 1) // self.W) * RH

    def set_blockers(self, closed, openable=None):
        """closed = set of object chars still solid ('barrier', 'door', 'gate').
        Rooms already seen are taken as they looked (self.known), with the
        object chars of `openable` left open when they are not closed any more."""
        self.solid = bytearray(self.base_solid)
        for room, ch, row, col, hgt in self.objects:
            if ch in closed:
                ox, oy = self.room_origin(room)
                for k in range(hgt):
                    self.solid[(oy + row + k) * self.cw + ox + col] = 1
        for room, (scr, sol) in self.known.items():
            cells = sol
            if openable:
                cells = bytes(0 if scr[i] in openable and openable[scr[i]] not in closed else sol[i]
                              for i in range(1000))
            self.overlay_room(room, cells)

    def overlay_room(self, room, solid_cells):
        """Live solidity of a room (1000 flags) over the level map."""
        ox, oy = self.room_origin(room)
        for r in range(RH):
            base = (oy + r) * self.cw + ox
            self.solid[base:base + RW] = bytes(solid_cells[r * RW:(r + 1) * RW])


# ----------------------------------------------------------- path search ---
def node_free(level):
    """free[r*cw+c] = the hero (1 column x 3 rows when aligned) fits at c, r..r+2."""
    import numpy as np
    cw, ch = level.cw, level.ch
    g = np.frombuffer(bytes(level.solid), dtype=np.uint8).reshape(ch, cw)
    f = np.zeros((ch, cw), dtype=np.uint8)
    f[:ch - 2] = ((g[:ch - 2] | g[1:ch - 1] | g[2:]) == 0)
    return bytearray(f.tobytes())


def bfs(level, free, start, goal_fn):
    """Shortest path of nodes from start to the first node with goal_fn true."""
    cw, ch = level.cw, level.ch
    sc, sr = start
    prev = {start: None}
    q = collections.deque([start])
    while q:
        c, r = q.popleft()
        if goal_fn(c, r):
            path = []
            n = (c, r)
            while n is not None:
                path.append(n)
                n = prev[n]
            return path[::-1]
        for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            nc, nr = c + dc, r + dr
            if not (0 <= nc < cw and 0 <= nr < ch - 2) or (nc, nr) in prev:
                continue
            if not free[nr * cw + nc]:
                continue
            if dc and dr and not (free[r * cw + nc] and free[nr * cw + c]):
                continue
            prev[(nc, nr)] = (c, r)
            q.append((nc, nr))
    return None


# ----------------------------------------------------------------- bot -----
class Bot:
    def __init__(self, args):
        self.args = args
        self.out = args.out
        os.makedirs(self.out, exist_ok=True)
        self.prg, self.sym = build(os.path.join(self.out, 'build'))
        self.v = Vice(self.prg, port=args.port, warp=not args.watch)
        self.v.checkpoint(self.sym['game_irq_end'])
        self.frame = 0
        self.fire_toggle = 0
        self.report = []
        self.log_f = open(os.path.join(self.out, 'log.txt'), 'w')

    def log(self, *a):
        s = ' '.join(str(x) for x in a)
        print(s, flush=True)
        self.log_f.write(s + '\n')
        self.log_f.flush()

    # --- memory ---
    def rd(self, name, n=1):
        return self.v.read(self.sym[name], n)

    def b(self, name):
        return self.rd(name)[0]

    def wr(self, name, data):
        self.v.write(self.sym[name], data)

    def step(self, joy):
        self.v.write(0xDC00, [0x7F & ~joy])
        self.v.run_to_stop()
        self.frame += 1
        if self.args.watch:              # stopping at every frame loses VICE's own speed limit:
            now = time.monotonic()       # 50 frames a second here, as on a PAL C64
            self.next_time = max(getattr(self, 'next_time', now), now - 0.1) + 0.02
            if self.next_time > now:
                time.sleep(self.next_time - now)

    def hero(self):
        x, msb = self.rd('hero_x', 2)
        y = self.b('hero_y')
        return x + 256 * (msb & 1), y

    def live_solid(self, fresh=False):
        """Screen and hero solidity of its cells (read again every 4 frames, or when asked)."""
        if fresh or self.frame - getattr(self, 'live_frame', -99) >= 4:
            if not hasattr(self, 'attr_solid'):
                attr = self.rd('char_attr', 256)
                self.attr_solid = bytes(1 if a & ATTR_SOLID_HERO else 0 for a in attr)
            scr = self.v.read(0x0400, 1000)
            self.live = (scr, scr.translate(self.attr_solid))
            self.live_frame = self.frame
        return self.live

    def shot(self, name):
        w, h, pix = self.v.display()
        save_png(os.path.join(self.out, name), w, h, pix)

    # --- the hero box, as .f_check_backgroud_collision ---
    @staticmethod
    def box(x, y):
        c0 = max(0, (x - 16) // 8)
        c1 = min(39, (x - 9) // 8)
        r0 = max(0, (y - 47) // 8)
        r1 = min(24, (y - 32) // 8)
        return c0, c1, r0, r1

    def blocked(self, solid, x, y):
        c0, c1, r0, r1 = self.box(x, y)
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                if solid[r * 40 + c]:
                    return True
        return False

    # --- one level ---
    def play_level(self, n):
        lv = Level(n)
        self.log('=== level %d (%dx%d rooms)' % (n, lv.W, lv.H))
        start_frame = self.frame
        rooms_seen = set()
        bumps, narrow = 0, set()
        path, plan_room, plan_frame = None, None, -999
        stuck = 0
        last = None
        target_mode = None
        while True:
            if self.frame - start_frame > self.args.max_frames:
                self.log('  !! timeout on level', n)
                return dict(level=n, ok=False, frames=self.frame - start_frame, rooms=len(rooms_seen),
                            bumps=bumps, narrow=sorted(narrow))
            if self.sym.get('tet_dying') and self.b('tet_dying'):
                res = dict(level=n, ok=True, frames=self.frame - start_frame, rooms=len(rooms_seen),
                           bumps=bumps, narrow=sorted(narrow), tetron='killed')
                self.log('  TETRON KILLED: level %d done: %d frames (%.0f s), %d rooms, %d bumps' %
                         (n, res['frames'], res['frames'] / 50, res['rooms'], bumps))
                self.shot('L%d_tetron_dying.png' % n)
                return res
            state = self.b('game_state')
            if self.args.debug and self.args.trace[0] <= self.frame <= self.args.trace[1]:
                self.log('  loop f%d state %d room %d refresh %d hero %s' % (self.frame, state, self.b('current_room'),
                         self.b('refresh_room'), self.hero()))
            if self.args.debug and self.frame % 500 == 1:
                self.log('  dbg f%d state %d level %d room %d refresh %d dying %d hero %s' % (
                    self.frame, state, self.b('current_level'), self.b('current_room'),
                    self.b('refresh_room'), self.b('hero_dying'), self.hero()))
                self.shot('dbg_%06d.png' % self.frame)
            if state != STATE_PLAYING:
                self.step(FIRE if self.frame % 20 < 10 else 0)    # title / pages: fire
                continue
            if self.b('current_level') != n:
                res = dict(level=n, ok=True, frames=self.frame - start_frame, rooms=len(rooms_seen),
                           bumps=bumps, narrow=sorted(narrow))
                self.log('  level %d done: %d frames (%.0f s), %d rooms, %d bumps, %d narrow nodes' %
                         (n, res['frames'], res['frames'] / 50, res['rooms'], bumps, len(narrow)))
                return res
            self.wr('cheat_safe', [1])
            if self.b('refresh_room') or self.b('hero_dying'):
                self.step(0)
                continue
            room = self.b('current_room')
            hx, hy = self.hero()
            scr, solid = self.live_solid()
            if room != getattr(self, 'live_room', None):
                self.live_room = room
                scr, solid = self.live_solid(fresh=True)
            if room not in rooms_seen:
                rooms_seen.add(room)
                self.step(0)                 # let the room settle, then a picture
                self.shot('L%d_R%02d.png' % (n, room))
                continue
            # what is still closed
            closed = set()
            gen_alive = not self.b('generator_destroyed')
            if gen_alive:
                closed.add('barrier')
            if not self.b('doors_open'):
                closed.add('door')
            if not self.b('exit_open'):
                closed.add('gate')
            # replan
            replan_every = 25 if target_mode and target_mode[0] == 'shoot' else 300
            if path is None or plan_room != room or self.frame - plan_frame > replan_every or stuck > 2:
                lv.known[room] = (scr, solid)
                lv.set_blockers(closed, self.openmap())
                free = node_free(lv)
                ox, oy = lv.room_origin(room)
                start = (ox + max(0, min(39, (hx - 16) // 8)), oy + max(0, min(22, (hy - 50) // 8)))
                path, target_mode = self.plan(lv, free, start, closed, room)
                plan_room, plan_frame, stuck = room, self.frame, 0
                if path is not None and len(path) > 1:
                    path = path[1:]          # the first node is where the hero already is
                if path is None:
                    self.log('  !! no path from room', room, 'node', start)
                    self.shot('L%d_stuck_R%02d.png' % (n, room))
                    return dict(level=n, ok=False, frames=self.frame - start_frame, rooms=len(rooms_seen),
                                bumps=bumps, narrow=sorted(narrow), stuck_room=room)
                for (c, r) in path:          # narrow: the hero fits only in this column
                    i = r * lv.cw + c
                    if 0 < c < lv.cw - 1 and not free[i - 1] and not free[i + 1]:
                        narrow.add(self.node_room(lv, c, r))
            if self.frame % 1000 == 0 and target_mode and target_mode[0] == 'wait':
                d = self.rd('enemies', 35)
                self.log('  wait: slots', ' '.join('%02x:%d,%d,h%d' % (d[5*i], d[5*i+1] + 256*(d[5*i+3]&1), d[5*i+2], d[5*i+4]) for i in range(7)),
                         'doors_open', self.b('doors_open'), 'exit_open', self.b('exit_open'), 'gen', self.b('generator_destroyed'))
                self.shot('L%d_wait_%06d.png' % (n, self.frame))
            if self.frame % 250 == 0:
                self.log('  f%d room %d hero %d,%d mode %s path %d next %s' % (
                    self.frame, room, hx, hy, target_mode[0], len(path), path[:3]))
            # choose the joystick
            joy = self.drive(lv, room, hx, hy, solid, path, target_mode)
            if joy == 0 and len(path) > 1 and self.args.debug and self.frame % 50 == 0:
                c, r = path[0]
                self.log('  idle: hero', hx, hy, 'path', path[:3], 'origin', lv.room_origin(room),
                         'blocked down', self.blocked(solid, hx, hy + 2), 'cells',
                         [solid[rr * 40 + (hx - 16) // 8] for rr in range(20, 25)],
                         'free', [free[(lv.room_origin(room)[1] + rr) * lv.cw + lv.room_origin(room)[0] + (hx - 16) // 8] for rr in range(18, 23)])
            moved_dir = joy & 15
            if self.args.debug and self.args.trace[0] <= self.frame <= self.args.trace[1]:
                self.log('  trace f%d room %d hero %d,%d joy %d path %s' % (self.frame, room, hx, hy, joy, path[:2]))
            self.step(joy)
            nx, ny = self.hero()
            if moved_dir and (nx, ny) == (hx, hy) and self.b('current_room') == room \
                    and self.b('current_level') == n and self.b('game_state') == STATE_PLAYING:
                stuck += 1
                if self.b('hero_bumped'):
                    bumps += 1
            else:
                stuck = 0
            if stuck == 3 and self.args.debug:
                c0, c1, r0, r1 = self.box(hx + 2 * sign(((joy >> 3) & 1) - ((joy >> 2) & 1)),
                                          hy + 2 * sign(((joy >> 1) & 1) - (joy & 1)))
                self.log('  stuck: hero', hx, hy, 'joy', joy, 'box', c0, c1, r0, r1)
                for r in range(max(0, r0 - 2), min(25, r1 + 3)):
                    self.log('   %2d ' % r + ' '.join('%02x' % scr[r * 40 + c] for c in range(max(0, c0 - 3), min(40, c1 + 4))))

    def node_room(self, lv, c, r):
        return 1 + (r // RH) * lv.W + c // RW

    def plan(self, lv, free, start, closed, room):
        """Path to an exit; if there is none, to the enemy that opens the way."""
        cw, ch = lv.cw, lv.ch

        def exit_goal(c, r):
            return c == 0 or c == cw - 1 or r == 0 or r == ch - 3

        p = bfs(lv, free, start, exit_goal)
        if p:
            return p, ('exit', None)
        # the last level has no exit: the Tetron (obj_tetron in the objects table)
        tet = [o for o in lv.objects if o[1] == 'obj_tetron']
        if tet:
            e = dict(room=tet[0][0], tetron=True, stretched=0, sprite='tetron', index=0)
            if e['room'] == room:
                p = self.plan_shot(lv, free, start, room, e)
                return (p, ('shoot', e)) if p else ([start], ('wait', e))
            ox, oy = lv.room_origin(e['room'])
            p = bfs(lv, free, start, lambda c, r: ox + 2 <= c < ox + RW - 2 and oy + 1 <= r < oy + RH - 4)
            return (p, ('goto', e)) if p else (None, None)
        # which closed objects stand in the way: the smallest set that, opened,
        # gives a way out; its opener must be reachable now (or, again, the
        # smallest set of objects on the way to it)
        goal = exit_goal
        for depth in range(4):
            e = self.opener(lv, start, closed, goal)
            if e is None:
                return None, None
            msg = ('way closed -> target', e['sprite'], 'in room', e['room'], 'depth', depth)
            if msg != getattr(self, 'last_msg', None):
                self.log('  ' + ' '.join(str(x) for x in msg))
                self.last_msg = msg
            if e['room'] == room:
                p = self.plan_shot(lv, free, start, room, e)
                if p:
                    return p, ('shoot', e)
                return [start], ('wait', e)
            if not e.get('tetron'):
                p = self.plan_shot(lv, free, start, e['room'], e, static=True)
                if p:
                    return p, ('goto', e)
            ox, oy = lv.room_origin(e['room'])
            goal = (lambda ox, oy: lambda c, r: ox + 2 <= c < ox + RW - 2 and oy + 1 <= r < oy + RH - 4)(ox, oy)
            p = bfs(lv, free, start, goal)
            if p:
                return p, ('goto', e)
        return None, None

    TESTS = {'barrier': lambda e: e['sprite'] == 'generator',
             'door': lambda e: e['stretched'] & 0x80,
             'gate': lambda e: e['stretched'] & 0x40}

    def opener(self, lv, start, closed, goal):
        """The enemy to kill first on the way to goal."""
        import itertools
        kinds = [k for k in ('barrier', 'gate', 'door') if k in closed]
        for size in range(1, len(kinds) + 1):
            for subset in itertools.combinations(kinds, size):
                lv.set_blockers(closed - set(subset), self.openmap())
                ok = bfs(lv, node_free(lv), start, goal)
                if not ok:
                    continue
                # an opener of this set that can be reached with everything as it is
                lv.set_blockers(closed, self.openmap())
                free = node_free(lv)
                best = None
                for kind in subset:
                    for e in lv.enemies:
                        if not self.TESTS[kind](e):
                            continue
                        ox, oy = lv.room_origin(e['room'])
                        if bfs(lv, free, start, lambda c, r: ox <= c < ox + RW and oy <= r < oy + RH):
                            return e
                        best = best or e
                if best:
                    return best     # not reachable yet: the caller looks for the way to it
        lv.set_blockers(closed, self.openmap())
        return None

    def openmap(self):
        return {self.sym[k]: k for k in ('barrier', 'door', 'gate') if k in self.sym}

    def enemy_live(self, e):
        """(sprite, x, y) of the enemy now, from its slot (enemies: 5 bytes a slot)."""
        if e.get('tetron'):
            x, hi = self.rd('tet_x', 2)
            return (0 if self.b('tet_on') else SPRITE_KILLED), x + 256 * hi, self.b('tet_y')
        if e['sprite'] == 'generator':          # its slot: the one with a generator picture
            d = self.v.read(self.sym['enemies'], 35)
            for i in range(7):
                if d[5 * i] in (GENERATOR, GENERATOR_2):
                    return d[5 * i], d[5 * i + 1] + 256 * (d[5 * i + 3] & 1), d[5 * i + 2]
            return SPRITE_KILLED, 0, 0
        # the slots are not in the order of the table: look for its picture
        # (inactive or active), or else the one with the most hits left
        d = self.v.read(self.sym['enemies'], 35)
        name = e['sprite']
        pics = {self.sym[k] for k in (name, name.replace('_inactive', '')) if k in self.sym}
        live = [i for i in range(7) if d[5 * i] != SPRITE_KILLED]
        pick = [i for i in live if d[5 * i] in pics]
        if not pick and live:
            pick = [max(live, key=lambda i: d[5 * i + 4])]
        if not pick:
            return SPRITE_KILLED, 0, 0
        i = pick[0]
        return d[5 * i], d[5 * i + 1] + 256 * (d[5 * i + 3] & 1), d[5 * i + 2]

    def plan_shot(self, lv, free, start, room, e, static=False):
        """Path to a node on the row of the enemy, with a free line of fire.
        static: the enemy is in another room, use its place in the level table."""
        if static:
            ex, ey = e['x'], e['y']          # the table has the same coordinates as the slots
        else:
            spr, ex, ey = self.enemy_live(e)
            if spr == SPRITE_KILLED:
                return None
        big = 2 if (e['stretched'] & 1) else 1
        w, h = (48, 63) if e.get('tetron') else (24 * big, 21 * big)
        er0 = (ey - 50) // 8
        er1 = (ey - 50 + h - 1) // 8
        ec0 = (ex - 24) // 8
        ec1 = (ex - 24 + w - 1) // 8
        ox, oy = lv.room_origin(room)
        s = lv.solid
        mid = (er0 + er1) // 2              # aim at the middle: round shapes miss on the edges
        lo, hi = (mid - 1, mid + 1) if er1 - er0 >= 3 else (er0, er1)

        def good(c, r):
            if not (ox <= c < ox + RW and oy <= r < oy + RH - 2):
                return False
            lc, lr = c - ox, r - oy
            gun = lr + 1                     # the shot goes along the middle row
            if not (lo <= gun <= hi):
                return False
            if lc + 3 < ec0:
                cols = range(lc + 1, ec0)
            elif lc - 3 > ec1:
                cols = range(ec1 + 1, lc)
            else:
                return False
            return all(not s[(oy + gun) * lv.cw + ox + k] for k in cols)

        return bfs(lv, free, start, good)

    def target(self, lv, room, c, r):
        """Pixel position of node c, r. Inside the room it stays off the edges where
        the game changes room (x 14 / 324, y 50 / 230), unless the node is in
        another room: then the hero has to cross."""
        ox, oy = lv.room_origin(room)
        tx, ty = 8 * (c - ox) + 16, 8 * (r - oy) + 50
        if self.node_room(lv, c, r) == room:
            tx, ty = max(16, min(322, tx)), max(52, min(228, ty))
        return tx, ty

    def drive(self, lv, room, hx, hy, solid, path, mode):
        # drop the nodes already reached
        while len(path) > 1:
            tx, ty = self.target(lv, room, *path[0])
            if abs(hx - tx) <= 1 and abs(hy - ty) <= 1:
                path.pop(0)
            else:
                break
        c, r = path[0]
        tx, ty = self.target(lv, room, c, r)
        kind = mode[0] if mode else None
        near = abs(hx - tx) <= 6 and hy == ty if kind == 'shoot' else (hx, hy) == (tx, ty)
        if len(path) == 1 and near:      # shooting: turning round moves him 2 pixels
            kind, e = mode
            if kind == 'exit':                   # push out of the level
                cw, ch = lv.cw, lv.ch
                if c == 0:
                    return LEFT
                if c == cw - 1:
                    return RIGHT
                if r == 0:
                    return UP
                return DOWN
            if kind == 'shoot':
                spr, ex, ey = self.enemy_live(e)
                want = 1 if ex > hx else 0
                if self.b('hero_facing') != want:
                    return RIGHT if want else LEFT
                self.fire_toggle ^= 1
                return FIRE if self.fire_toggle else 0
            return 0
        dx, dy = sign(tx - hx), sign(ty - hy)
        for ddx, ddy in ((dx, dy), (dx, 0), (0, dy)):
            if not (ddx or ddy):
                continue
            if not self.blocked(solid, hx + 2 * ddx, hy + 2 * ddy) or \
                    not (0 <= hx + 2 * ddx and hx + 2 * ddx <= 340 and 40 <= hy + 2 * ddy <= 240):
                j = 0
                if ddx > 0: j |= RIGHT
                if ddx < 0: j |= LEFT
                if ddy > 0: j |= DOWN
                if ddy < 0: j |= UP
                return j
        return 0

    def run(self):
        for _ in range(250):
            self.step(0)
        first = self.args.level
        if first != 1:
            self.wr('current_level', [first])       # as F3/F5 would: start from that level
        results = []
        for n in range(first, first + self.args.levels):
            while self.b('game_state') != STATE_PLAYING:
                self.step(FIRE if self.frame % 20 < 10 else 0)
            if n != first and self.b('current_level') != n:
                break
            res = self.play_level(n)
            results.append(res)
            if not res['ok']:
                break
        json.dump(results, open(os.path.join(self.out, 'report.json'), 'w'), indent=1)
        self.v.close()
        return results


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--level', type=int, default=1)
    ap.add_argument('--levels', type=int, default=1)
    ap.add_argument('--out', default='/tmp/hero_bot')
    ap.add_argument('--max-frames', type=int, default=30000)
    ap.add_argument('--port', type=int, default=6570)
    ap.add_argument('--debug', action='store_true')
    ap.add_argument('--trace', type=int, nargs=2, default=[0, -1])
    ap.add_argument('--watch', action='store_true', help='no warp: watch the game at normal speed')
    args = ap.parse_args()
    Bot(args).run()


if __name__ == '__main__':
    main()
