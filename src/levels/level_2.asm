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
    ;       SPRITE             X       Y       MSB      STRETCHED
    !byte $01,      $01                ; room 1
        !byte   generator,         $4E,    $8C,    $00,     $01
    !byte $02,      $02                ; room 2
        !byte   reaver_inactive,   $12,    $AC,    $01,     $00
        !byte   drone_inactive,    $34,    $AC,    $00,     $00
    !byte $03,      $03                ; room 3
        !byte   summoner,          $4F,    $A7,    $00,     $01
        !byte   drone_inactive,    $B4,    $84,    $00,     $00
        !byte   drone_inactive,    $B4,    $94,    $00,     $00
    !byte $04,      $03                ; room 4
        !byte   summoner,          $8F,    $6F,    $00,     $01
        !byte   reaver_inactive,   $44,    $CC,    $00,     $00
        !byte   drone_inactive,    $14,    $4C,    $01,     $00
    !byte $05,      $02                ; room 5
        !byte   drone_inactive,    $34,    $84,    $00,     $00
        !byte   drone_inactive,    $94,    $6C,    $00,     $00
    !byte $06,      $03                ; room 6
        !byte   crusher_inactive,  $44,    $D4,    $00,     $00
        !byte   drone_inactive,    $B4,    $5E,    $00,     $00
        !byte   drone_inactive,    $A4,    $A4,    $00,     $00
    !byte $07,      $02                ; room 7
        !byte   summoner,          $FF,    $67,    $00,     $01
        !byte   drone_inactive,    $E4,    $DE,    $00,     $00
    !byte $08,      $02                ; room 8
        !byte   drone_inactive,    $64,    $54,    $00,     $00
        !byte   drone_inactive,    $14,    $44,    $01,     $00
    !byte $0A,      $02                ; room 10
        !byte   crusher_inactive,  $14,    $7E,    $01,     $00
        !byte   drone_inactive,    $14,    $B6,    $01,     $00
    !byte $0B,      $01                ; room 11
        !byte   hunter_inactive,   $54,    $CD,    $00,     $00
    !byte $0C,      $03                ; room 12
        !byte   reaver_inactive,   $32,    $66,    $01,     $00
        !byte   drone_inactive,    $A4,    $BC,    $00,     $00
        !byte   drone_inactive,    $74,    $54,    $00,     $00
    !byte $0D,      $01                ; room 13
        !byte   hunter_inactive,   $34,    $75,    $00,     $00
    !byte $0E,      $01                ; room 14
        !byte   hunter_inactive,   $FC,    $B3,    $00,     $00
    !byte $0F,      $02                ; room 15
        !byte   summoner,          $CF,    $B7,    $00,     $01
        !byte   hunter_inactive,   $EC,    $B3,    $00,     $00
    !byte $FF               ; end of table

level_2_objects
    ;       ROOM   CHAR       ROW  COLUMN  HEIGHT
    !byte   7,     barrier,   16,  31,     5
    !byte   16,    powerup,   20,  25,     1
    !byte $FF               ; end of table
