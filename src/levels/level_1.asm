; *****************************************************************************
; ** LEVEL BLOCK (listed in level_table, main.asm)
; **   +0 width in rooms, +1 height in rooms (first 2 bytes of NAME.compressed.bin), +2/+3 enemies table offset
; **      (relative to the level start: the block can be loaded anywhere),
; **   +4 rooms packed 1 bit per cell (1 = wall, 0 = empty, bit 7 first),
; **      125 bytes each, row by row, left to right (tools/levels/pack_all.py).
; **   Room n (1-based) is at +4 + (n-1)*125; up/down = -/+ width.
; ** Enemies table: room, count, then count * (SPRITE X Y MSB STRETCHED);
; ** rooms in increasing order, $FF at the end.
; *****************************************************************************
; Level 1: CharPad project level_1.ctm (map = grid of 3x3 rooms),
; packed by tools/levels/pack_all.py
    !bin "../resources/levels/level_1.compressed.bin", 2         ; width, height (from CharPad)
    !word level_1_enemies - level_1   ; relative to the level start
    !bin "../resources/levels/level_1.compressed.bin", , 2       ; rooms

level_1_enemies    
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
