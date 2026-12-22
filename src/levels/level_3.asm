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
    ;       SPRITE             X       Y       MSB      STRETCHED
    !byte $01,      $02                ; room 1
        !byte   summoner,          $2F,    $97,    $00,     $01
        !byte   summoner,          $4F,    $A7,    $00,     $01
    !byte $02,      $02                ; room 2
        !byte   summoner,          $6F,    $C7,    $00,     $01
        !byte   drone_inactive,    $84,    $44,    $00,     $00
    !byte $05,      $01                ; room 5
        !byte   hunter_inactive,   $FC,    $AB,    $00,     $00
    !byte $06,      $02                ; room 6
        !byte   summoner,          $1F,    $47,    $01,     $01
        !byte   reaver_inactive,   $32,    $C6,    $01,     $00
    !byte $07,      $01                ; room 7
        !byte   generator,         $0E,    $84,    $01,     $01
    !byte $08,      $02                ; room 8
        !byte   reaver_inactive,   $92,    $6C,    $00,     $00
        !byte   drone_inactive,    $C4,    $6C,    $00,     $00
    !byte $09,      $03                ; room 9
        !byte   crusher_inactive,  $24,    $94,    $01,     $00
        !byte   crusher_inactive,  $B4,    $8C,    $00,     $00
        !byte   drone_inactive,    $C4,    $5C,    $00,     $00
    !byte $0A,      $02                ; room 10
        !byte   summoner,          $FF,    $97,    $00,     $01
        !byte   hunter_inactive,   $EC,    $93,    $00,     $00
    !byte $0B,      $03                ; room 11
        !byte   summoner,          $3F,    $97,    $00,     $01
        !byte   drone_inactive,    $F4,    $64,    $00,     $00
        !byte   drone_inactive,    $C4,    $54,    $00,     $00
    !byte $0C,      $03                ; room 12
        !byte   reaver_inactive,   $C4,    $AC,    $00,     $00
        !byte   drone_inactive,    $A4,    $54,    $00,     $00
        !byte   drone_inactive,    $A4,    $D4,    $00,     $00
    !byte $0D,      $01                ; room 13
        !byte   summoner,          $AF,    $87,    $00,     $01
    !byte $0E,      $06                ; room 14
        !byte   drone_inactive,    $94,    $94,    $00,     $00
        !byte   drone_inactive,    $A4,    $9C,    $00,     $00
        !byte   drone_inactive,    $B4,    $AC,    $00,     $00
        !byte   drone_inactive,    $C4,    $B4,    $00,     $00
        !byte   drone_inactive,    $D4,    $9C,    $00,     $00
        !byte   drone_inactive,    $C4,    $6E,    $00,     $00
    !byte $0F,      $03                ; room 15
        !byte   crusher_inactive,  $14,    $54,    $01,     $00
        !byte   crusher_inactive,  $34,    $C4,    $01,     $00
        !byte   drone_inactive,    $E4,    $66,    $00,     $00
    !byte $10,      $02                ; room 16
        !byte   summoner,          $5F,    $9F,    $00,     $01
        !byte   hunter_inactive,   $34,    $8D,    $00,     $00
    !byte $11,      $03                ; room 17
        !byte   reaver_inactive,   $86,    $A4,    $00,     $00
        !byte   drone_inactive,    $94,    $4C,    $00,     $00
        !byte   drone_inactive,    $04,    $4C,    $01,     $00
    !byte $12,      $02                ; room 18
        !byte   hunter_inactive,   $34,    $85,    $00,     $00
        !byte   hunter_inactive,   $34,    $A5,    $00,     $00
    !byte $13,      $03                ; room 19
        !byte   crusher_inactive,  $44,    $CE,    $00,     $00
        !byte   crusher_inactive,  $B4,    $94,    $00,     $00
        !byte   drone_inactive,    $14,    $CE,    $01,     $00
    !byte $14,      $02                ; room 20
        !byte   drone_inactive,    $E4,    $84,    $00,     $00
        !byte   drone_inactive,    $04,    $5E,    $01,     $00
    !byte $15,      $03                ; room 21
        !byte   summoner,          $6F,    $A7,    $00,     $01
        !byte   drone_inactive,    $A4,    $84,    $00,     $00
        !byte   drone_inactive,    $74,    $84,    $00,     $00
    !byte $16,      $01                ; room 22
        !byte   hunter_inactive,   $64,    $B5,    $00,     $00
    !byte $17,      $02                ; room 23
        !byte   hunter_inactive,   $A4,    $B5,    $00,     $00
        !byte   drone_inactive,    $A4,    $84,    $00,     $00
    !byte $18,      $02                ; room 24
        !byte   hunter_inactive,   $12,    $C5,    $01,     $00
        !byte   drone_inactive,    $84,    $6C,    $00,     $00
    !byte $FF               ; end of table

level_3_objects
    ;       ROOM   CHAR       ROW  COLUMN  HEIGHT
    !byte   6,     powerup,   7,   23,     1
    !byte   8,     barrier,   10,  33,     4
    !byte   11,    barrier,   4,   11,     5
    !byte   12,    barrier,   13,  25,     5
    !byte $FF               ; end of table
