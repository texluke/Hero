; Level 3 (format: see level_1.asm): CharPad project level_3.ctm
; (map = grid of 5x5 rooms), packed by tools/levels/pack_all.py.
; Rooms and enemies from the original game, converted by
; tools/levels/make_from_original.py.
    !bin "../resources/levels/level_3.compressed.bin", 2         ; width, height (from CharPad)
    !word level_3_enemies - level_3   ; relative to the level start
    !byte 25                ; start room
    !byte <168, >168, 130   ; start position of the hero: X, MSB, Y
    !word level_3_objects - level_3
    !bin "../resources/levels/level_3.compressed.bin", , 2       ; rooms

level_3_enemies
    ;       SPRITE                X       Y       MSB      STRETCHED
    !byte $01,      $02                ; room 1
        !byte   summoner,             $1F,    $98,    $00,     $01
        !byte   summoner,             $3F,    $A8,    $00,     $01
    !byte $02,      $02                ; room 2
        !byte   summoner,             $6F,    $C6,    $00,     $01
        !byte   drone_inactive,       $7C,    $40,    $00,     $00
    !byte $03,      $01                ; room 3
        !byte   annihilator_inactive, $30,    $8E,    $00,     $81   ; boss
    !byte $05,      $01                ; room 5
        !byte   hunter_inactive,      $F4,    $AA,    $00,     $00
    !byte $06,      $02                ; room 6
        !byte   summoner,             $1F,    $48,    $01,     $01
        !byte   reaver_inactive,      $2C,    $C6,    $01,     $00
    !byte $07,      $01                ; room 7
        !byte   generator,            $00,    $7E,    $01,     $01
    !byte $08,      $02                ; room 8
        !byte   reaver_inactive,      $8C,    $68,    $00,     $00
        !byte   drone_inactive,       $BC,    $68,    $00,     $00
    !byte $09,      $03                ; room 9
        !byte   crusher_inactive,     $1C,    $90,    $01,     $00
        !byte   crusher_inactive,     $AC,    $88,    $00,     $00
        !byte   drone_inactive,       $BC,    $58,    $00,     $00
    !byte $0A,      $02                ; room 10
        !byte   summoner,             $FF,    $98,    $00,     $01
        !byte   hunter_inactive,      $E4,    $92,    $00,     $00
    !byte $0B,      $03                ; room 11
        !byte   summoner,             $2F,    $98,    $00,     $01
        !byte   drone_inactive,       $EC,    $60,    $00,     $00
        !byte   drone_inactive,       $BC,    $50,    $00,     $00
    !byte $0C,      $03                ; room 12
        !byte   reaver_inactive,      $BC,    $A8,    $00,     $00
        !byte   drone_inactive,       $9C,    $50,    $00,     $00
        !byte   drone_inactive,       $9C,    $D0,    $00,     $00
    !byte $0D,      $01                ; room 13
        !byte   summoner,             $AF,    $86,    $00,     $01
    !byte $0E,      $06                ; room 14
        !byte   drone_inactive,       $8C,    $90,    $00,     $00
        !byte   drone_inactive,       $9C,    $98,    $00,     $00
        !byte   drone_inactive,       $AC,    $A8,    $00,     $00
        !byte   drone_inactive,       $BC,    $B0,    $00,     $00
        !byte   drone_inactive,       $CC,    $98,    $00,     $00
        !byte   drone_inactive,       $BC,    $6E,    $00,     $00
    !byte $0F,      $03                ; room 15
        !byte   crusher_inactive,     $0C,    $50,    $01,     $00
        !byte   crusher_inactive,     $2C,    $C0,    $01,     $00
        !byte   drone_inactive,       $DC,    $66,    $00,     $00
    !byte $10,      $02                ; room 16
        !byte   summoner,             $4F,    $A0,    $00,     $01
        !byte   hunter_inactive,      $2C,    $8A,    $00,     $00
    !byte $11,      $03                ; room 17
        !byte   reaver_inactive,      $7C,    $9E,    $00,     $00
        !byte   drone_inactive,       $8C,    $48,    $00,     $00
        !byte   drone_inactive,       $FC,    $48,    $00,     $00
    !byte $12,      $02                ; room 18
        !byte   hunter_inactive,      $2C,    $80,    $00,     $00
        !byte   hunter_inactive,      $2C,    $A0,    $00,     $00
    !byte $13,      $03                ; room 19
        !byte   crusher_inactive,     $3C,    $CE,    $00,     $00
        !byte   crusher_inactive,     $AC,    $90,    $00,     $00
        !byte   drone_inactive,       $0C,    $CE,    $01,     $00
    !byte $14,      $02                ; room 20
        !byte   drone_inactive,       $DC,    $80,    $00,     $00
        !byte   drone_inactive,       $FC,    $5E,    $00,     $00
    !byte $15,      $03                ; room 21
        !byte   summoner,             $6F,    $A6,    $00,     $01
        !byte   drone_inactive,       $9C,    $80,    $00,     $00
        !byte   drone_inactive,       $6C,    $80,    $00,     $00
    !byte $16,      $01                ; room 22
        !byte   hunter_inactive,      $5C,    $B0,    $00,     $00
    !byte $17,      $02                ; room 23
        !byte   hunter_inactive,      $9C,    $B0,    $00,     $00
        !byte   drone_inactive,       $9C,    $80,    $00,     $00
    !byte $18,      $02                ; room 24
        !byte   hunter_inactive,      $0C,    $C4,    $01,     $00
        !byte   drone_inactive,       $7C,    $68,    $00,     $00
    !byte $FF               ; end of table

level_3_objects
    ;       ROOM   CHAR            ROW  COLUMN  HEIGHT
    !byte   3,     door,           12,  1,      3
    !byte   4,     heart,          20,  18,     1
    !byte   4,     obj_checkpoint, 18,  20,     1
    !byte   6,     powerup,        7,   23,     1
    !byte   8,     barrier,        10,  33,     4
    !byte   11,    barrier,        4,   11,     5
    !byte   12,    barrier,        13,  25,     5
    !byte   13,    obj_checkpoint, 12,  24,     1
    !byte   14,    heart,          23,  25,     1
    !byte   16,    obj_checkpoint, 19,  18,     1
    !byte   22,    heart,          20,  23,     1
    !byte $FF               ; end of table
