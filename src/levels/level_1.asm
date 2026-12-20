; *****************************************************************************
; ** LEVEL BLOCK (assembled at LEVEL, see main.asm)
; **   +0 width in rooms, +1 height in rooms, +2/+3 enemies table address,
; **   +4 rooms: 1000 bytes each (40x25 chars), row by row, left to right.
; **   Room n (1-based) is at LEVEL_ROOMS + (n-1)*1000; up/down = -/+ width.
; ** Enemies table: room, count, then count * (SPRITE X Y MSB STRETCHED);
; ** rooms in increasing order, $FF at the end.
; *****************************************************************************
; Level 1: 3x3 rooms (CharPad: level_1_remapped.ctm)
    !byte 3, 3
    !word level_enemies
    !bin "../resources/hero_levels_uncompressed.bin"

level_enemies    
    !byte $01,      $01
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   generator,         $3F,    $6A,    $00,     $01
    !byte $02,      $02               
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   reaver_inactive,   $3A,    $8A,    $00,     $00
        !byte   hunter_inactive,   $A4,    $80,    $00,     $00
    !byte $03,      $02        
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   drone_inactive,    $00,    $62,    $01,     $00   
        !byte   summoner,          $E0,    $80,    $00,     $01
    !byte $04,      $03
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   drone_inactive,    $9A,    $7A,    $00,     $00   
        !byte   drone_inactive,    $3A,    $62,    $01,     $00   
        !byte   reaver_inactive,   $20,    $BC,    $00,     $00            
    !byte $05,      $02    
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   drone_inactive,    $EA,    $88,    $00,     $00   
        !byte   crusher_inactive,  $3A,    $5A,    $01,     $00   
    !byte $06,      $00    
    !byte $07,      $03
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   drone_inactive,    $20,    $C6,    $00,     $00   
        !byte   drone_inactive,    $9C,    $BC,    $00,     $00
        !byte   drone_inactive,    $20,    $3A,    $00,     $00
    !byte $08,      $00
        ; STARTING ROOM NO ENEMIS                   
    !byte $09,      $03
        ;       SPRITE             X       Y       MSB      STRETCHED
        !byte   drone_inactive,    $9C,    $C8,    $00,     $00   
        !byte   drone_inactive,    $30,    $60,    $01,     $00   
        !byte   reaver_inactive,   $30,    $C0,    $01,     $00
    !byte $FF               ; end of table
