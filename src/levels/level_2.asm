; Level 2 (format: see level_1.asm): CharPad project level_2.ctm
; (map = grid of 4x4 rooms), packed by tools/levels/pack_all.py.
; Rooms and enemies from the original game, converted by
; tools/levels/make_from_original.py.
    !bin "../resources/levels/level_2.compressed.bin", 2         ; width, height (from CharPad)
    !word level_2_enemies - level_2   ; relative to the level start
    !byte 9                 ; start room
    !byte <168, >168, 138   ; start position of the hero: X, MSB, Y
    !word level_2_objects - level_2
    !bin "../resources/levels/level_2.compressed.bin", , 2       ; rooms

level_2_enemies
    ;       SPRITE                X       Y       MSB      STRETCHED
    !byte $01,      $01                ; room 1
        !byte   generator,            $40,    $86,    $00,     $01
    !byte $02,      $02                ; room 2
        !byte   reaver_inactive,      $12,    $A8,    $01,     $00
        !byte   drone_inactive,       $2C,    $A6,    $00,     $00
    !byte $03,      $03                ; room 3
        !byte   summoner,             $3F,    $A8,    $00,     $01
        !byte   drone_inactive,       $AC,    $80,    $00,     $00
        !byte   drone_inactive,       $AC,    $90,    $00,     $00
    !byte $04,      $03                ; room 4
        !byte   summoner,             $8F,    $70,    $00,     $01
        !byte   reaver_inactive,      $3C,    $C8,    $00,     $00
        !byte   drone_inactive,       $0C,    $48,    $01,     $00
    !byte $05,      $02                ; room 5
        !byte   drone_inactive,       $2C,    $80,    $00,     $00
        !byte   drone_inactive,       $8C,    $68,    $00,     $00
    !byte $06,      $03                ; room 6
        !byte   crusher_inactive,     $3C,    $CE,    $00,     $00
        !byte   drone_inactive,       $AC,    $5E,    $00,     $00
        !byte   drone_inactive,       $9C,    $A0,    $00,     $00
    !byte $07,      $02                ; room 7
        !byte   summoner,             $EF,    $68,    $00,     $01
        !byte   drone_inactive,       $DC,    $DE,    $00,     $00
    !byte $08,      $02                ; room 8
        !byte   drone_inactive,       $5C,    $50,    $00,     $00
        !byte   drone_inactive,       $0C,    $40,    $01,     $00
    !byte $0A,      $02                ; room 10
        !byte   crusher_inactive,     $0C,    $7E,    $01,     $00
        !byte   drone_inactive,       $0C,    $B6,    $01,     $00
    !byte $0B,      $01                ; room 11
        !byte   hunter_inactive,      $4C,    $C8,    $00,     $00
    !byte $0C,      $03                ; room 12
        !byte   reaver_inactive,      $2C,    $66,    $01,     $00
        !byte   drone_inactive,       $9C,    $B8,    $00,     $00
        !byte   drone_inactive,       $6C,    $50,    $00,     $00
    !byte $0D,      $01                ; room 13
        !byte   hunter_inactive,      $2C,    $72,    $00,     $80   ; boss
    !byte $0E,      $01                ; room 14
        !byte   hunter_inactive,      $F4,    $B2,    $00,     $00
    !byte $0F,      $02                ; room 15
        !byte   summoner,             $BF,    $B8,    $00,     $01
        !byte   hunter_inactive,      $E4,    $B2,    $00,     $00
    !byte $FF               ; end of table

level_2_objects
    ;       ROOM   CHAR            ROW  COLUMN  HEIGHT
    !byte   4,     door,           13,  7,      3
    !byte   7,     barrier,        16,  31,     5
    !byte   8,     obj_checkpoint, 15,  26,     1
    !byte   12,    heart,          12,  19,     1
    !byte   13,    heart,          23,  18,     1
    !byte   16,    powerup,        20,  25,     1
    !byte $FF               ; end of table
