; *****************************************************************************
; ** JETPACK: the hero leaves a dot of 2x2 pixels every 12 pixels he moves, under the
; ** jetpack. The dots stay where they are and go out after a while: 3 in a row while he
; ** flies (as obj_flame of the original). They are chars (FLAME_FIRST: 16 positions
; ** inside the cell), only on empty cells.
; *****************************************************************************
MAX_FLAMES    = 3
FLAME_EVERY   = 6               ; frames of movement (2 pixels each)
FLAME_LIFE    = MAX_FLAMES * FLAME_EVERY
FLAME_X_LEFT  = 16              ; the dot inside the sprite of the hero, facing left
FLAME_X_RIGHT = 6               ; and right
FLAME_Y       = 14

; New room: they are not on the screen any more
.f_flames_reset
    LDA #$00
    STA flame_life
    STA flame_life + 1
    STA flame_life + 2
    RTS

; Take them all away from the screen
.f_flames_remove
    LDX #MAX_FLAMES - 1
-
    LDA flame_life, x
    BEQ +
    JSR .f_flame_off
+
    DEX
    BPL -
    RTS

; Every frame: the old ones go out
.f_flame_step
    LDX #MAX_FLAMES - 1
-
    LDA flame_life, x
    BEQ +
    DEC flame_life, x
    BNE +
    JSR .f_flame_off
+
    DEX
    BPL -
    RTS

; Put out flame X. Keeps X
.f_flame_off
    LDA #$00
    STA flame_life, x
    LDY flame_row, x
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    LDY flame_col, x
    LDA ($FD), y
    CMP flame_char, x           ; something else has taken the place
    BNE +
    LDA #empty
    STA ($FD), y
+
flame_no
    RTS

; After .f_move_hero: he has moved, maybe it is time for a new one
.f_flame_new
    LDA hero_moved
    BEQ flame_no
    LDA hero_bumped             ; stopped by a wall
    ORA refresh_room            ; gone to another room
    BNE flame_no
    DEC flame_wait
    BNE flame_no
    LDA #FLAME_EVERY
    STA flame_wait
    ; the oldest one gives its place
    LDX flame_next
    LDA flame_life, x
    BEQ +
    JSR .f_flame_off
+
    ; column, and pixel inside the cell
    LDY #24 - FLAME_X_LEFT
    LDA hero_facing
    BEQ +
    LDY #24 - FLAME_X_RIGHT
+
    STY flame_t
    LDA hero_x
    SEC
    SBC flame_t
    STA flame_t
    LDA hero_x_msb
    AND #$01
    SBC #$00
    BMI flame_none              ; out of the screen
    LSR
    LDA flame_t
    ROR
    LSR
    LSR
    STA flame_col, x
    LDA flame_t
    LSR
    AND #%00000011
    STA flame_t
    ; row
    LDA hero_y
    SEC
    SBC #50 - FLAME_Y
    PHA
    LSR
    LSR
    LSR
    STA flame_row, x
    TAY
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    ; char = 4 * row of the dot + column of the dot
    PLA
    AND #%00000110
    ASL
    ORA flame_t
    CLC
    ADC #FLAME_FIRST
    STA flame_char, x
    LDY flame_col, x
    LDA ($FD), y
    CMP #empty
    BEQ +
    CMP #FLAME_FIRST            ; an older dot may be replaced
    BCC flame_none
    CMP #FLAME_END
    BCS flame_none
+
    LDA flame_char, x
    STA ($FD), y
    LDA #FLAME_LIFE
    STA flame_life, x
    DEX
    BPL +
    LDX #MAX_FLAMES - 1
+
    STX flame_next
flame_none
    RTS

flame_life                      ; frames left, $00 = off
    !fill MAX_FLAMES, $00
flame_row
    !fill MAX_FLAMES, $00
flame_col
    !fill MAX_FLAMES, $00
flame_char
    !fill MAX_FLAMES, $00
flame_next
    !byte $00
flame_wait                      ; frames of movement before the next one
    !byte FLAME_EVERY
flame_t
    !byte $00
