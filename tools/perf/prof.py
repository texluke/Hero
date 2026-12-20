# prof.py <src> <room> <out> : measure max raster lines of single routines
import sys, shutil, os, re, subprocess
src, room, out = sys.argv[1:4]
w = os.path.dirname(out)
shutil.rmtree(w + '/p', ignore_errors=True)
shutil.copytree(src + '/src', w + '/p/src'); shutil.copytree(src + '/resources', w + '/p/resources')
def sub(f, a, b, cnt=None):
    p = w + '/p/src/' + f; s = open(p).read()
    assert a in s, a
    s = s.replace(a, b) if cnt is None else s.replace(a, b, cnt); open(p, 'w').write(s)
p0 = w + '/p/src/variables.asm'; t0 = open(p0).read()
t0, n0 = re.subn(r'(current_room\s*\n\s*!byte )\$[0-9A-Fa-f]+', lambda m: m.group(1) + '$' + room, t0); assert n0; open(p0, 'w').write(t0)
sub('title.asm', 'game_state\n    !byte STATE_TITLE', 'game_state\n    !byte STATE_PLAYING')
sub('main.asm', '    JSR .f_show_title\n', '    JSR .f_start_game\n')
import re
tramp = []
def wrap(f, call, addr):
    p = w + '/p/src/' + f; t = open(p).read()
    name = 'prof_' + call.strip('.').replace('.', '_')
    t, n = re.subn(r'^(    JSR )' + re.escape(call) + r'[ \t]*$', r'\g<1>' + name, t, flags=re.M)
    assert n, call
    open(p, 'w').write(t)
    tramp.append(f'''{name}
    LDA $D012
    PHA
    JSR {call}
    STA prof_a
    PHP
    PLA
    STA prof_p
    PLA
    STA prof_t0
    LDA $D012
    SEC
    SBC prof_t0
    CMP {addr}
    BCC +
    STA {addr}
+   LDA prof_p
    PHA
    LDA prof_a
    PLP
    RTS
''')
wrap('enemy.asm', '.f_enemy_aim', '$02A8')
wrap('enemy.asm', '.f_enemy_box_blocked', '$02A9')
wrap('main.asm', '.f_move_enemies', '$02A7')
wrap('main.asm', '.f_move_hero', '$02AA')
wrap('main.asm', '.f_move_bullets', '$02AB')
wrap('main.asm', '.f_check_hero_bullets_collision', '$02AC')
sub('main.asm', '!source "src/title.asm"', '!source "src/title.asm"\nprof_t0 !byte 0\nprof_a !byte 0\nprof_p !byte 0\n' + ''.join(tramp))
subprocess.check_call(['acme', '-f', 'cbm', '--cpu', '6510', '-I', w + '/p', '-o', out, 'main.asm'], cwd=w + '/p/src')
