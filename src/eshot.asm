; *****************************************************************************
; ** ENEMY SHOTS
; **
; ** Chars, not sprites: a ball of 4x4 pixels that never leaves its cell, in 3x3
; ** positions, 2 pixels apart. Any angle, 8.8 fixed point. They pass under
; ** everything that is not an empty cell (texts, sparks, bullets, hearts) and
; ** stop on what is solid for the enemies.
; ** Unit = 2 pixels: x 0..159, y 0..99 in one byte, cell = value / 4.
; ** Who shoots, how often and how: kind_fire_xx at the end.
; *****************************************************************************
MAX_ESHOTS = 16

; all off (new room, new game)
.f_eshots_clear
    LDX #MAX_ESHOTS - 1
    LDA #$00
    STA eshot_hit
-
    STA es_on, x
    DEX
    BPL -
    RTS

; Called every frame. A shot on the hero only sets eshot_hit: the damage is given
; by .f_check_hero_enemy_collision, last of the frame
.f_move_eshots
    LDA refresh_room        ; the hero is already in another room
    BEQ +
    RTS
+
    ; blink: big ball for 4 frames, small for 2
    LDX eshot_blink
    DEX
    BPL +
    LDX #$05
+
    STX eshot_blink
    LDA #ESHOT_BIG
    CPX #$02
    BCS +
    LDA #ESHOT_SMALL
+
    STA eshot_base
    ; top left of the area of the hero, in our units:
    ; (sprite - border + HERO_BOX_x0 - 3) / 2
    LDA hero_x
    SEC
    SBC #24 - HERO_BOX_X0 + 3
    TAY
    LDA hero_x_msb
    AND #$01
    SBC #$00
    LSR
    TYA
    ROR
    STA eshot_hero_x
    LDA hero_y
    SEC
    SBC #50 - HERO_BOX_Y0 + 3
    LSR
    STA eshot_hero_y

    LDX #MAX_ESHOTS - 1
eshot_loop
    LDA es_on, x
    BNE +
    BEQ eshot_next          ; always
eshot_off
    JSR .f_eshot_erase
eshot_gone
    LDA #$00
    STA es_on, x
eshot_next
    DEX
    BPL eshot_loop
    RTS
+
    ; move
    LDA es_xf, x
    CLC
    ADC es_vxl, x
    STA es_xf, x
    LDA es_x, x
    ADC es_vxh, x
    STA es_x, x
    LDA es_yf, x
    CLC
    ADC es_vyl, x
    STA es_yf, x
    LDA es_y, x
    ADC es_vyh, x
    STA es_y, x
    ; cell: X still the shot
    CMP #100                ; out of the screen (also above: $FF..)
    BCS eshot_off
    LSR
    LSR
    STA eshot_row
    LDA es_x, x
    CMP #160
    BCS eshot_off
    LSR
    LSR
    STA eshot_col
    CMP es_col, x
    BNE eshot_new_cell
    LDA eshot_row
    CMP es_row, x
    BEQ eshot_draw
eshot_new_cell
    JSR .f_eshot_erase
    LDA eshot_row
    STA es_row, x
    LDA eshot_col
    STA es_col, x
eshot_draw
    LDY es_row, x
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    LDY es_col, x
    LDA ($FD), y
    CMP #empty
    BEQ +
    CMP #ESHOT_FIRST
    BCC eshot_over
    CMP #ESHOT_END
    BCS eshot_over
+
    ; free cell: char of the position inside it
    LDA es_y, x
    AND #$03
    ASL
    ASL
    STA eshot_t
    LDA es_x, x
    AND #$03
    ORA eshot_t
    TAY
    LDA eshot_pos, y
    CLC
    ADC eshot_base
    LDY es_col, x
    STA ($FD), y
eshot_check_hero
    LDA hero_safe
    BNE eshot_next_2
    LDA es_x, x
    SEC
    SBC eshot_hero_x
    CMP #(HERO_BOX_X1 - HERO_BOX_X0 + 3) / 2 + 1
    BCS eshot_next_2
    LDA es_y, x
    SEC
    SBC eshot_hero_y
    CMP #(HERO_BOX_Y1 - HERO_BOX_Y0 + 3) / 2 + 1
    BCS eshot_next_2
    INC eshot_hit
    JSR .f_eshot_erase
    JMP eshot_gone
eshot_over
    ; something is there: pass under it, or stop
    TAY
    LDA char_attr, y
    AND #ATTR_SOLID_ENEMY
    BEQ eshot_check_hero
    JMP eshot_gone          ; already erased from the old cell
eshot_next_2
    JMP eshot_next

; Take shot X away from its cell, if it is drawn there. Keeps X
.f_eshot_erase
    LDY es_row, x
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    LDY es_col, x
    LDA ($FD), y
    CMP #ESHOT_FIRST
    BCC +
    CMP #ESHOT_END
    BCS +
    LDA #empty
    STA ($FD), y
+
    RTS

; New shot from eshot_x0 / eshot_y0. A = angle (0..63), eshot_speed = ESPEED_xxx.
; No free slot: no shot
.f_eshot_new
    AND #63
    STA eshot_t
    LDX #MAX_ESHOTS - 1
-
    LDA es_on, x
    BEQ +
    DEX
    BPL -
    RTS
+
    INC es_on, x
    LDA #$00
    STA es_xf, x
    STA es_yf, x
    LDA eshot_x0
    STA es_x, x
    LSR
    LSR
    STA es_col, x
    LDA eshot_y0
    STA es_y, x
    LSR
    LSR
    STA es_row, x
    LDA eshot_t
    ORA eshot_speed
    TAY
    LDA es_vel_lo, y
    STA es_vxl, x
    LDA es_vel_hi, y
    STA es_vxh, x
    LDA eshot_t             ; vy(angle) = vx(angle - 16)
    SEC
    SBC #16
    AND #63
    ORA eshot_speed
    TAY
    LDA es_vel_lo, y
    STA es_vyl, x
    LDA es_vel_hi, y
    STA es_vyh, x
    RTS

; *****************************************************************************
; ** WHO SHOOTS: called every frame for every living enemy (enemy_index, enemy_type,
; ** enemy_x / msb / y set)
; *****************************************************************************
.f_enemy_fire
    LDX enemy_index
    LDY enemy_type
    LDA kind_fire_every, y
    BEQ +                   ; it does not shoot
    INC enemy_fire_t, x
    CMP enemy_fire_t, x
    BEQ ++
+
    RTS
++
    LDA #$00
    STA enemy_fire_t, x
    ; the shot starts in the point that aims, the center of the enemy
    LDA enemy_x
    CLC
    ADC kind_aim_x, y
    STA eshot_x0
    LDA enemy_msb
    ADC #$00
    STA eshot_t
    LDA eshot_x0
    SEC
    SBC #24 - 12 + 2        ; border - half sprite + half ball
    STA eshot_x0
    LDA eshot_t
    SBC #$00
    LSR
    ROR eshot_x0
    LDA enemy_y
    CLC
    ADC kind_aim_y, y
    SEC
    SBC #50 - 10 + 2
    LSR
    STA eshot_y0
    LDA kind_fire_lo, y
    STA eshot_jump + 1
    LDA kind_fire_hi, y
    STA eshot_jump + 2
eshot_jump
    JMP $0000

; GENERATOR: a wild shot in the 90 degrees in front of it and an aimed one; every
; 5th time a fan of 9 instead. In front = towards the far side of the room
.f_fire_generator
    LDA #$00                ; to the right
    LDY eshot_x0
    CPY #80
    BCC +
    LDA #32                 ; to the left
+
    SEC
    SBC #GEN_FAN_HALF
    STA eshot_angle
    INC enemy_fire_n, x
    LDA enemy_fire_n, x
    CMP #GEN_FAN_EVERY
    BEQ fire_fan
    LDA #ESPEED_WILD
    STA eshot_speed
    JSR .f_random
    AND #GEN_FAN_HALF * 2 - 1
    CLC
    ADC eshot_angle
    JSR .f_eshot_new
    LDA #ESPEED_AIMED
    STA eshot_speed
    JSR .f_aim_angle
    JMP .f_eshot_new
fire_fan
    LDA #$00
    STA enemy_fire_n, x
    LDA #ESPEED_AIMED
    STA eshot_speed
    LDA #GEN_FAN_SHOTS
    STA eshot_n
-
    LDA eshot_angle
    JSR .f_eshot_new
    INC eshot_angle
    INC eshot_angle
    DEC eshot_n
    BNE -
    RTS

GEN_FAN_EVERY = 5
GEN_FAN_SHOTS = 9
GEN_FAN_HALF  = 8               ; 45 degrees (64 = 360), 2 steps between the shots

;                     DRONE  REAVER  CRUSHER  HUNTER  GENERATOR  SUMMONER  ANNIHILATOR
; frames between two shots (original steps * 1.25), 0 = it does not shoot
kind_fire_every
    !byte             0,     0,      0,       0,      100,       0,        0
kind_fire_lo
    !byte             0,     0,      0,       0,      <.f_fire_generator, 0, 0
kind_fire_hi
    !byte             0,     0,      0,       0,      >.f_fire_generator, 0, 0

; speeds: start in es_vel (max 4), pixels per frame / 2 (our unit). Not * 0.8 as the
; enemies: our hero is 25% faster than the original one, and so are the shots
ESPEED_WILD  = 0
ESPEED_AIMED = 64
es_vel_lo
    +vel_part 1.90 / 2, 0
    +vel_part 1.70 / 2, 0
es_vel_hi
    +vel_part 1.90 / 2, 1
    +vel_part 1.70 / 2, 1

; position inside the cell (y & 3, x & 3) -> char: the last one cannot go further
eshot_pos
    !byte 0, 1, 2, 2
    !byte 3, 4, 5, 5
    !byte 6, 7, 8, 8
    !byte 6, 7, 8, 8

es_on
    !fill MAX_ESHOTS, $00
es_xf
    !fill MAX_ESHOTS, $00
es_x
    !fill MAX_ESHOTS, $00
es_yf
    !fill MAX_ESHOTS, $00
es_y
    !fill MAX_ESHOTS, $00
es_vxl
    !fill MAX_ESHOTS, $00
es_vxh
    !fill MAX_ESHOTS, $00
es_vyl
    !fill MAX_ESHOTS, $00
es_vyh
    !fill MAX_ESHOTS, $00
es_row                      ; cell where it is
    !fill MAX_ESHOTS, $00
es_col
    !fill MAX_ESHOTS, $00
enemy_fire_t                ; per enemy slot: frames since the last shot, shots
    !fill MAX_ENEMIES, $00
enemy_fire_n
    !fill MAX_ENEMIES, $00
eshot_hit                   ; <> 0: a shot has hit the hero in this frame
    !byte $00
eshot_blink
    !byte $00
eshot_base
    !byte $00
eshot_hero_x
    !byte $00
eshot_hero_y
    !byte $00
eshot_row
    !byte $00
eshot_col
    !byte $00
eshot_t
    !byte $00
eshot_n
    !byte $00
eshot_x0
    !byte $00
eshot_y0
    !byte $00
eshot_angle
    !byte $00
eshot_speed
    !byte $00
