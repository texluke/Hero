; *****************************************************************************
; ** LEVEL BLOCK (listed in level_table, main.asm)
; **   +0 width in rooms, +1 height in rooms (first 2 bytes of NAME.compressed.bin), +2/+3 enemies table offset
; **      (relative to the level start: the block can be loaded anywhere),
; **   +4 start room, +5 X, +6 X msb, +7 Y of the hero,
; **   +8/+9 objects table offset (relative, like the enemies),
; **   +10 rooms packed 1 bit per cell (1 = wall, 0 = empty, bit 7 first),
; **      125 bytes each, row by row, left to right (tools/levels/pack_all.py).
; **   Room n (1-based) is at +10 + (n-1)*125; up/down = -/+ width.
; ** Enemies table: room, count, then count * (SPRITE X Y MSB STRETCHED);
; ** rooms in increasing order, $FF at the end.
; ** Objects table: ROOM CHAR ROW COLUMN HEIGHT (chars put on the screen after the
; ** walls, .f_place_objects), $FF at the end.
; *****************************************************************************
; Level 1 (format: see level_1.asm): CharPad project level_1.ctm
; (map = grid of 3x3 rooms), packed by tools/levels/pack_all.py.
; Rooms and enemies from the original game, converted by
; tools/levels/make_from_original.py.
    !bin "../resources/levels/level_1.compressed.bin", 2         ; width, height (from CharPad)
    !word level_1_enemies - level_1   ; relative to the level start
    !byte 8                 ; start room
    !byte <160, >160, 150   ; start position of the hero: X, MSB, Y
    !word level_1_objects - level_1
    !bin "../resources/levels/level_1.compressed.bin", , 2       ; rooms

level_1_enemies
    ;       SPRITE                X       Y       MSB      STRETCHED
    !byte $01,      $01                ; room 1
        !byte   generator,            $3F,    $62,    $00,     $01
    !byte $02,      $02                ; room 2
        !byte   hunter_inactive,      $92,    $64,    $00,     $00
        !byte   reaver_inactive,      $5C,    $84,    $00,     $00
    !byte $03,      $03                ; room 3
        !byte   summoner,             $EF,    $6E,    $00,     $81   ; boss
        !byte   reaver_inactive,      $DC,    $8E,    $00,     $00
        !byte   drone_inactive,       $EC,    $58,    $00,     $00
    !byte $04,      $02                ; room 4
        !byte   reaver_inactive,      $2C,    $B0,    $00,     $00
        !byte   drone_inactive,       $0C,    $40,    $01,     $00
    !byte $05,      $02                ; room 5
        !byte   crusher_inactive,     $1C,    $68,    $01,     $00
        !byte   drone_inactive,       $BC,    $9E,    $00,     $00
    !byte $07,      $03                ; room 7
        !byte   drone_inactive,       $2C,    $50,    $00,     $00
        !byte   drone_inactive,       $6C,    $D8,    $00,     $00
        !byte   drone_inactive,       $8C,    $BE,    $00,     $00
    !byte $09,      $03                ; room 9
        !byte   reaver_inactive,      $2C,    $BE,    $01,     $00
        !byte   drone_inactive,       $2C,    $50,    $01,     $00
        !byte   drone_inactive,       $BC,    $C6,    $00,     $00
    !byte $FF               ; end of table

level_1_objects
    ;       ROOM   CHAR            ROW  COLUMN  HEIGHT
    !byte   2,     heart,          8,   21,     1
    !byte   3,     door,           10,  33,     3
    !byte   4,     heart,          11,  21,     1
    !byte   4,     obj_checkpoint, 10,  18,     1
    !byte   5,     barrier,        12,  15,     4
    !byte   6,     powerup,        11,  19,     1
    !byte $FF               ; end of table
