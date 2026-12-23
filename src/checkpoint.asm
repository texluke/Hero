; *****************************************************************************
; ** CHECKPOINTS (objects table: obj_checkpoint)
; ** Touching one makes it the place where the hero comes back when he loses a life,
; ** until he touches another one or changes level; the enemies of its room explode
; ** and do not come back while it is the active one (as in the original).
; *****************************************************************************

CHECK_ICON_DY = 3               ; rows from the post up to the C

; X = row, Y = column of the top left char of the post
.f_checkpoint_draw
    STX checkpoint_row
    STY checkpoint_col
    LDA #CHECK_POST
    JSR .f_checkpoint_2x2
    LDA current_room
    CMP checkpoint_room         ; active: no C
    BEQ +
    LDA #CHECK_ICON
    BNE .f_checkpoint_icon      ; always
+
    RTS

; A = first char: draw the C in its place, or A = empty: erase it
.f_checkpoint_icon
    PHA
    LDA checkpoint_row
    SEC
    SBC #CHECK_ICON_DY
    TAX
    LDY checkpoint_col
    PLA
; 4 chars from A (4 times the same if it is empty) at row X, column Y
.f_checkpoint_2x2
    JSR checkpoint_put
    INY
    JSR checkpoint_put
    INX
    DEY
    JSR checkpoint_put
    INY
checkpoint_put
    STA checkpoint_char
    JSR .f_put_char
    LDA checkpoint_char
    CMP #empty
    BEQ +
    CLC
    ADC #$01
+
    RTS

; Every frame, after the hero has moved
.f_checkpoint_step
    LDA checkpoint_touched
    BEQ +
    LDA #$00
    STA checkpoint_touched
    LDA refresh_room
    BNE +                       ; he is leaving, or he has just lost a life
    LDA current_room
    CMP checkpoint_room
    BNE ++
+
    RTS
++
    STA checkpoint_room
    STA level_start             ; from now on he starts here
    LDA hero_x
    STA level_start + 1
    LDA hero_x_msb
    STA level_start + 2
    LDA hero_y
    STA level_start + 3
    LDA #empty
    JSR .f_checkpoint_icon
    JSR .f_eshots_remove
    ; the enemies explode (not a boss, nor a generator: they open the way)
    LDX #MAX_ENEMIES - 1
checkpoint_enemy
    CPX boss_slot
    BEQ checkpoint_next
    STX checkpoint_char
    TXA
    ASL
    ASL
    ADC checkpoint_char         ; (carry clear)
    TAY
    LDA enemies, y
    CMP #sprite_enemy_killed
    BEQ checkpoint_next
    CMP #generator
    BEQ checkpoint_next
    LDA #$00
    STA enemies + 4, y          ; no hits left
    STX enemy_index
    STY enemy_array_index
    LDA #sprite_exposion_frame_1
    JSR .f_update_enemy_sprite
    LDX enemy_index
checkpoint_next
    DEX
    BPL checkpoint_enemy
    JMP .f_checkpoint_text

checkpoint_room                 ; room of the active one, $00 = none
    !byte $00
checkpoint_touched
    !byte $00
checkpoint_row
    !byte $00
checkpoint_col
    !byte $00
checkpoint_char
    !byte $00
