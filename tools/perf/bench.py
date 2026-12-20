# Build a test copy measuring raster lines used by .f_move_enemies (max) and
# showing it as 2 hex digits at top-right of the screen.
import sys, shutil, os, re, subprocess
src, room, out = sys.argv[1], sys.argv[2], sys.argv[3]
level = sys.argv[4] if len(sys.argv) > 4 else '1'   # optional: level number
w = os.path.dirname(out)
shutil.rmtree(w + '/b', ignore_errors=True)
shutil.copytree(src + '/src', w + '/b/src'); shutil.copytree(src + '/resources', w + '/b/resources')
p = w + '/b/src/variables.asm'; s = open(p).read()
s, n = re.subn(r'(current_room\s*\n\s*!byte )\$[0-9A-Fa-f]+', lambda m: m.group(1) + '$' + room, s); assert n; open(p, 'w').write(s)
s, n = re.subn(r'(current_level[^\n]*\n\s*!byte )\$[0-9A-Fa-f]+', lambda m: m.group(1) + '$%02X' % int(level), s); assert n; open(p, 'w').write(s)
p = w + '/b/src/title.asm'; s = open(p).read()   # skip title: start immediately
s = s.replace('game_state\n    !byte STATE_TITLE', 'game_state\n    !byte STATE_PLAYING'); open(p, 'w').write(s)
p = w + '/b/src/main.asm'; s = open(p).read()
s = s.replace('    JSR .f_show_title\n', '    JSR .f_start_game\n')
s = s.replace('    JSR .f_move_enemies', '''    LDA $D012
    STA bench_t0
    JSR .f_move_enemies
    LDA $D012
    SEC
    SBC bench_t0
    CMP bench_max
    BCC +
    STA bench_max
    STA $02A7
+   LDA bench_max
    LSR
    LSR
    LSR
    LSR
    TAX
    LDA bench_hex, x
    STA $0400+37
    LDA bench_max
    AND #$0F
    TAX
    LDA bench_hex, x
    STA $0400+38''')
s += '''
bench_t0 !byte 0
bench_max !byte 0
bench_hex !byte $30,$31,$32,$33,$34,$35,$36,$37,$38,$39,$01,$02,$03,$04,$05,$06
'''
open(p, 'w').write(s)
subprocess.check_call(['acme', '-f', 'cbm', '--cpu', '6510', '-I', w + '/b', '-o', out, 'main.asm'], cwd=w + '/b/src')
