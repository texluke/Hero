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
MAX_MINES  = 5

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

; The same, taking them away from the screen too
.f_eshots_remove
    LDX #MAX_ESHOTS - 1
-
    LDA es_on, x
    BEQ +
    JSR .f_eshot_erase
+
    DEX
    BPL -
    BMI .f_eshots_clear     ; always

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
    LDA #$00
    STA eshot_core
    LDA es_look, x
    BEQ +
    JMP eshot_laser
+
    LDA eshot_col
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
    CLC
    ADC eshot_core
    SEC
    SBC eshot_hero_x
    CMP #(HERO_BOX_X1 - HERO_BOX_X0 + 3) / 2 + 1
    BCS eshot_next_2
    LDA es_y, x
    CLC
    ADC eshot_core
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

; ---------- laser: 2x2 chars, its position is the top left corner. It moves by whole
; ---------- cells: it is fast. Only the middle hits and is stopped by the walls
eshot_laser
    LDA es_x, x
    CMP #156                ; it needs 2 columns and 2 rows
    BCS eshot_laser_off
    LDA es_y, x
    CMP #96
    BCS eshot_laser_off
    CLC
    ADC #$02
    STA eshot_core          ; ($02 later)
    LSR
    LSR
    TAY
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    LDA es_x, x
    CLC
    ADC #$02
    LSR
    LSR
    TAY
    LDA ($FD), y
    TAY
    LDA char_attr, y
    AND #ATTR_SOLID_ENEMY
    BNE eshot_laser_off
    LDA #$02
    STA eshot_core
    LDA eshot_row
    CMP es_row, x
    BNE +
    LDA eshot_col
    CMP es_col, x
    BEQ ++
+
    JSR .f_eshot_erase
    LDA eshot_row
    STA es_row, x
    LDA eshot_col
    STA es_col, x
++
    LDA #$01
    JSR .f_laser_cells
    JMP eshot_check_hero
eshot_laser_off
    JMP eshot_off

; Draw (A = $01) or erase ($00) the 4 cells of laser X, only where there is nothing
; else. Keeps X
.f_laser_cells
    STA laser_draw
    LDA es_look, x
    STA laser_char
    LDY es_row, x
    JSR laser_row
    INY
laser_row
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    STY eshot_t
    LDY es_col, x
    JSR laser_cell
    INY
    JSR laser_cell
    LDY eshot_t
    RTS
laser_cell
    LDA ($FD), y
    CMP #empty
    BEQ +
    CMP #LASER_FIRST
    BCC ++
    CMP #LASER_END
    BCS ++
+
    LDA laser_draw
    BEQ +
    LDA laser_char
    BNE +++                 ; always
+
    LDA #empty
+++
    STA ($FD), y
++
    INC laser_char
    RTS

; Take shot X away from its cell, if it is drawn there. Keeps X
.f_eshot_erase
    LDA es_look, x
    BEQ +
    LDA #$00
    BEQ .f_laser_cells      ; always
+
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
    LDX #MAX_ESHOTS - 1
    BNE +                   ; always
; The same for a mine: very slow, so they can take only some of the slots
.f_eshot_mine
    LDX #ESPEED_MINE
    STX eshot_speed
    LDX #MAX_MINES - 1
+
    AND #63
    STA eshot_t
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
    STA es_look, x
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
    LDA eshot_speed
    JSR .f_eshot_vel_ptr
    LDY eshot_t
    LDA ($FD), y
    STA es_vxl, x
    TYA
    SEC                     ; vy(angle) = vx(angle - 16)
    SBC #16
    AND #63
    TAY
    LDA ($FD), y
    STA es_vyl, x
    TYA
    ORA #64                 ; high bytes
    TAY
    LDA ($FD), y
    STA es_vyh, x
    LDA eshot_t
    ORA #64
    TAY
    LDA ($FD), y
    STA es_vxh, x
    RTS

; New laser: as .f_eshot_new, but A = angle also gives its picture
.f_laser_new
    AND #63
    JSR .f_eshot_new
    TXA
    BMI +                   ; no free slot
    LDA eshot_t             ; direction 0..7 -> first of its 4 chars
    CLC
    ADC #$04
    LSR
    AND #%00011100
    CLC
    ADC #LASER_FIRST
    STA es_look, x
    LDA es_x, x             ; from the ball to its top left corner
    SEC
    SBC #$02
    STA es_x, x
    CMP #156
    BCS ++
    LSR
    LSR
    STA es_col, x
    LDA es_y, x
    SEC
    SBC #$02
    STA es_y, x
    CMP #96
    BCS ++
    LSR
    LSR
    STA es_row, x
+
    RTS
++
    LDA #$00                ; out of the screen
    STA es_on, x
    RTS

; A = ESPEED_xxx -> $FD/$FE = its table: vx for 64 angles, low then high bytes
.f_eshot_vel_ptr
    LSR
    STA $FE
    LDA #$00
    ROR
    STA $FD                 ; (carry clear)
    LDA $FE
    ADC #>ESHOT_VEL
    STA $FE
    RTS

; At startup: build the tables in ESHOT_VEL, vx = speed * cos(angle)
.f_eshots_init
    LDX #NUM_ESPEEDS - 1
eshots_init_speed
    STX eshot_n
    TXA
    JSR .f_eshot_vel_ptr
    LDY #63
eshots_init_angle
    ; |cos|: angles 0..16 of the table, sign in eshot_t
    LDA #$00
    STA eshot_t
    TYA
    CMP #33
    BCC +
    EOR #63                 ; 64 - angle (carry set)
    ADC #$00
+
    CMP #17
    BCC +
    INC eshot_t
    EOR #$FF                ; 32 - angle (carry set)
    ADC #32
+
    TAX
    LDA eshot_cos, x
    STA eshot_row
    LDX eshot_n
    LDA eshot_speeds, x
    STA eshot_col
    ; A:eshot_row = eshot_row * eshot_col
    LDA #$00
    LDX #$08
    LSR eshot_row
-
    BCC +
    CLC
    ADC eshot_col
+
    ROR
    ROR eshot_row
    DEX
    BNE -
    ASL eshot_row           ; / 128 -> 8.8
    ROL
    STA eshot_row
    LDA #$00
    ROL
    STA eshot_col
    LDA eshot_t
    BEQ +
    LDA #$00
    SEC
    SBC eshot_row
    STA eshot_row
    LDA #$00
    SBC eshot_col
    STA eshot_col
+
    LDA eshot_row
    STA ($FD), y
    TYA
    ORA #64
    TAY
    LDA eshot_col
    STA ($FD), y
    TYA
    AND #63
    TAY
    DEY
    BPL eshots_init_angle
    LDX eshot_n
    DEX
    BMI +
    JMP eshots_init_speed
+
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
    JSR .f_eshot_origin
    LDA kind_fire_lo, y
    STA eshot_jump + 1
    LDA kind_fire_hi, y
    STA eshot_jump + 2
eshot_jump
    JMP $0000

; Y = kind: eshot_x0 / y0 = the point that aims, the center of the enemy at
; enemy_x / msb / y. Keeps X and Y
.f_eshot_origin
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
    RTS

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

; SUMMONER: a shot anywhere above it; every SUMMON_EVERY shots it calls an enemy
SUMMON_EVERY = 3
.f_fire_summoner
    LDA #ESPEED_AIMED
    STA eshot_speed
    JSR .f_random
    AND #31
    ORA #32
    JSR .f_eshot_new
    LDX enemy_index
    INC enemy_fire_n, x
    LDA enemy_fire_n, x
    CMP #SUMMON_EVERY
    BNE +
    LDA #$00
    STA enemy_fire_n, x
    JMP .f_summon
+
    RTS

; HUNTER: an aimed shot every time it aims
.f_fire_hunter
    LDA #ESPEED_HUNTER
    STA eshot_speed
    JSR .f_aim_angle
    JMP .f_eshot_new

; ANNIHILATOR: called every frame, enemy_fire_n = its timeline. It moves; a cross of 4
; and a mine; it stops and aims; 3 shots in a row, each one faster, and a mine; it moves
; again, once to the hero and once anywhere
.f_fire_annihilator
    LDA #T_MOVE + 1         ; the re-aim of .f_update_enemy is not used
    STA enemy_timer, x
    INC enemy_fire_n, x
    LDA enemy_fire_n, x
    CMP #ANNI_CROSS
    BEQ anni_cross
    CMP #ANNI_STOP
    BEQ anni_stop
    CMP #ANNI_SHOT_1
    BEQ anni_shot_1
    CMP #ANNI_SHOT_2
    BEQ anni_shot_2
    CMP #ANNI_SHOT_3
    BEQ anni_shot_3
    CMP #ANNI_END
    BEQ anni_end
    RTS
anni_cross
    LDA #ESPEED_ANNI
    STA eshot_speed
    LDA enemy_pattern, x    ; once diagonal, once straight
    EOR #$01
    ASL
    ASL
    ASL
    STA eshot_angle
    LDA #$04
    STA eshot_n
-
    LDA eshot_angle
    JSR .f_eshot_new
    LDA eshot_angle
    CLC
    ADC #16
    STA eshot_angle
    DEC eshot_n
    BNE -
anni_mine
    JSR .f_random
    JMP .f_eshot_mine
anni_stop
    JSR .f_enemy_aim
    LDX enemy_index
    LDA #$00
    STA en_vxl, x
    STA en_vxh, x
    STA en_vyl, x
    STA en_vyh, x
    RTS
anni_shot_1
    LDA #ESPEED_ANNI
    JSR anni_shot
    JMP anni_mine
anni_shot_2
    LDA #ESPEED_ANNI_2
    BNE anni_shot           ; always
anni_shot_3
    LDA #ESPEED_ANNI_3
anni_shot
    STA eshot_speed
    LDA enemy_angle, x
    JMP .f_eshot_new
anni_end
    LDA #$00
    STA enemy_fire_n, x
    LDA enemy_pattern, x
    EOR #$01
    STA enemy_pattern, x
    BEQ +
    JMP .f_enemy_aim
+
    JSR .f_random
    AND #63
    STA enemy_angle, x
    JMP .f_enemy_set_velocity

; frames (original steps * 1.25)
ANNI_CROSS  = 50
ANNI_STOP   = 100
ANNI_SHOT_1 = 104
ANNI_SHOT_2 = 108
ANNI_SHOT_3 = 111
ANNI_END    = 150

GEN_FAN_EVERY = 5
GEN_FAN_SHOTS = 9
GEN_FAN_HALF  = 8               ; 45 degrees (64 = 360), 2 steps between the shots

;                     DRONE  REAVER  CRUSHER  HUNTER  GENERATOR  SUMMONER  ANNIHILATOR
; frames between two shots (original steps * 1.25), 0 = it does not shoot
kind_fire_every
    !byte             0,     0,      0,       85,     100,       50,       1
kind_fire_lo
    !byte             0,     0,      0,       <.f_fire_hunter, <.f_fire_generator, <.f_fire_summoner, <.f_fire_annihilator
kind_fire_hi
    !byte             0,     0,      0,       >.f_fire_hunter, >.f_fire_generator, >.f_fire_summoner, >.f_fire_annihilator

; speeds: pixels per frame = original pixels per step. Not * 0.8 as the enemies: our
; hero is 25% faster than the original one, and so are the shots
!macro espeed .s { !byte int(.s * 64.0 + 0.5) }     ; / 2 (our unit) * 128
ESPEED_WILD   = 0
ESPEED_AIMED  = 1
ESPEED_HUNTER = 2
ESPEED_ANNI   = 3
ESPEED_ANNI_2 = 4
ESPEED_ANNI_3 = 5
ESPEED_MINE   = 6
NUM_ESPEEDS   = 7
eshot_speeds
    +espeed 1.9
    +espeed 1.7
    +espeed 3.0
    +espeed 2.6
    +espeed 3.2
    +espeed 3.8
    +espeed 0.5
eshot_cos
    !for .a, 0, 16 { !byte int(255.0 * cos(float(.a) * 2.0 * PI / 64.0) + 0.5) }
ESHOT_VEL = $C700           ; 128 bytes per speed, made by .f_eshots_init (max 8)

; position inside the cell (y & 3, x & 3) -> char: the last one cannot go further
eshot_pos
    !byte 0, 1, 2, 2
    !byte 3, 4, 5, 5
    !byte 6, 7, 8, 8
    !byte 6, 7, 8, 8

; per shot, in the free RAM after the speed tables (es_on: .f_eshots_clear, the others
; are written by .f_eshot_new)
ES_VARS = $CA80
es_on    = ES_VARS + 0 * MAX_ESHOTS
es_xf    = ES_VARS + 1 * MAX_ESHOTS
es_x     = ES_VARS + 2 * MAX_ESHOTS
es_yf    = ES_VARS + 3 * MAX_ESHOTS
es_y     = ES_VARS + 4 * MAX_ESHOTS
es_vxl   = ES_VARS + 5 * MAX_ESHOTS
es_vxh   = ES_VARS + 6 * MAX_ESHOTS
es_vyl   = ES_VARS + 7 * MAX_ESHOTS
es_vyh   = ES_VARS + 8 * MAX_ESHOTS
es_row   = ES_VARS + 9 * MAX_ESHOTS                      ; cell where it is
es_col   = ES_VARS + 10 * MAX_ESHOTS
es_look  = ES_VARS + 11 * MAX_ESHOTS                     ; $00 = ball, or the first char of a laser
laser_draw
    !byte $00
laser_char
    !byte $00
eshot_core                  ; from the position to the part that hits
    !byte $00
enemy_fire_t                ; per enemy slot: frames since the last shot, shots
    !fill MAX_ENEMIES, $00
enemy_fire_n
    !fill MAX_ENEMIES, $00
enemy_pattern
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
