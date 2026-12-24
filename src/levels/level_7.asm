; Level 7 (format: see level_1.asm): CharPad project level_7.ctm
; (map = grid of 3x3 rooms), packed by tools/levels/pack_all.py.
; Rooms and enemies from the original game, converted by
; tools/levels/make_from_original.py.
    !bin "../resources/levels/level_7.compressed.bin", 2         ; width, height (from CharPad)
    !word level_7_enemies - level_7   ; relative to the level start
    !byte 5                 ; start room
    !byte <168, >168, 146   ; start position of the hero: X, MSB, Y
    !word level_7_objects - level_7
    !bin "../resources/levels/level_7.compressed.bin", , 2       ; rooms

level_7_enemies
    ;       SPRITE                X       Y       MSB      STRETCHED
    !byte $01,      $07                ; room 1
        !byte   hunter_inactive,      $5C,    $D0,    $00,     $00
        !byte   drone_inactive,       $4C,    $58,    $00,     $00
        !byte   drone_inactive,       $9C,    $48,    $00,     $00
        !byte   drone_inactive,       $EC,    $70,    $00,     $00
        !byte   drone_inactive,       $8C,    $80,    $00,     $00
        !byte   drone_inactive,       $0C,    $98,    $01,     $00
        !byte   drone_inactive,       $CC,    $A8,    $00,     $00
    !byte $02,      $04                ; room 2
        !byte   summoner,             $4F,    $C6,    $00,     $01
        !byte   summoner,             $4F,    $30,    $00,     $01
        !byte   summoner,             $4F,    $60,    $00,     $01
        !byte   summoner,             $4F,    $90,    $00,     $01
    !byte $03,      $07                ; room 3
        !byte   annihilator_inactive, $A0,    $3E,    $00,     $41   ; opens the exit
        !byte   summoner,             $9F,    $50,    $00,     $01
        !byte   hunter_inactive,      $AC,    $82,    $00,     $00
        !byte   crusher_inactive,     $2C,    $80,    $01,     $00
        !byte   crusher_inactive,     $2C,    $80,    $00,     $00
        !byte   crusher_inactive,     $6C,    $40,    $00,     $00
        !byte   crusher_inactive,     $EC,    $40,    $00,     $00
    !byte $04,      $04                ; room 4
        !byte   generator,            $C0,    $8E,    $00,     $01
        !byte   hunter_inactive,      $AC,    $98,    $00,     $00
        !byte   drone_inactive,       $AC,    $48,    $00,     $00
        !byte   drone_inactive,       $AC,    $D0,    $00,     $00
    !byte $06,      $07                ; room 6
        !byte   summoner,             $1F,    $C8,    $00,     $01
        !byte   summoner,             $5F,    $C8,    $00,     $01
        !byte   summoner,             $9F,    $C8,    $00,     $01
        !byte   summoner,             $DF,    $C8,    $00,     $01
        !byte   hunter_inactive,      $0C,    $94,    $01,     $00
        !byte   reaver_inactive,      $2C,    $BE,    $01,     $00
        !byte   reaver_inactive,      $BC,    $60,    $00,     $00
    !byte $07,      $02                ; room 7
        !byte   summoner,             $BF,    $B6,    $00,     $01
        !byte   summoner,             $AF,    $50,    $00,     $01
    !byte $08,      $04                ; room 8
        !byte   hunter_inactive,      $2C,    $5A,    $00,     $00
        !byte   hunter_inactive,      $2C,    $D8,    $01,     $00
        !byte   crusher_inactive,     $EC,    $80,    $00,     $00
        !byte   reaver_inactive,      $2C,    $3E,    $01,     $00
    !byte $09,      $07                ; room 9
        !byte   annihilator_inactive, $10,    $9E,    $01,     $81   ; boss
        !byte   summoner,             $9F,    $C6,    $00,     $01
        !byte   hunter_inactive,      $FC,    $D8,    $00,     $00
        !byte   reaver_inactive,      $2C,    $58,    $00,     $00
        !byte   reaver_inactive,      $2C,    $58,    $01,     $00
        !byte   reaver_inactive,      $2C,    $B6,    $00,     $00
        !byte   reaver_inactive,      $2C,    $B6,    $01,     $00
    !byte $FF               ; end of table

level_7_objects
    ;       ROOM   CHAR            ROW  COLUMN  HEIGHT
    !byte   2,     heart,          23,  25,     1
    !byte   3,     gate,           0,   16,     1
    !byte   3,     gate,           0,   17,     1
    !byte   3,     gate,           0,   18,     1
    !byte   3,     gate,           0,   19,     1
    !byte   3,     gate,           0,   20,     1
    !byte   3,     gate,           0,   21,     1
    !byte   3,     gate,           0,   22,     1
    !byte   3,     gate,           0,   23,     1
    !byte   4,     barrier,        1,   23,     6
    !byte   4,     barrier,        1,   25,     6
    !byte   4,     barrier,        19,  23,     5
    !byte   4,     barrier,        19,  25,     5
    !byte   6,     barrier,        16,  33,     4
    !byte   6,     door,           8,   35,     3
    !byte   6,     obj_checkpoint, 9,   28,     1
    !byte   7,     barrier,        6,   27,     3
    !byte   7,     barrier,        11,  19,     3
    !byte   7,     door,           11,  11,     3
    !byte   7,     powerup,        6,   5,      1
    !byte   8,     heart,          23,  19,     1
    !byte $FF               ; end of table
