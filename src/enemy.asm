; *****************************************************************************
; ** ENEMIES
; **
; ** Every enemy slot (0..6, a virtual sprite of src/mux.asm) has:
; **   - a 5 byte row in "enemies"  : SPRITE, X, Y, MSB, HITS  (shared with bullet.asm)
; **   - enemy_kind,  slot          : index in the ENEMY KINDS tables below
; **   - enemy_timer, slot          : frames since the enemy appeared (timeline)
; **   - enemy_angle, slot          : current direction, 0..63 (0 = right, 16 = down)
; **   - en_xf/en_yf, slot          : sub-pixel part of the position
; **   - en_vxl/vxh, en_vyl/vyh     : velocity, 8.8 fixed point (signed)
; **
; ** Behaviour of every kind is defined only by the tables at the end of this
; ** file: to change how an enemy moves, change its line in the tables.
; *****************************************************************************

.f_position_enemies
    ; hide all the enemies (virtual sprites, src/mux.asm)
    LDX #MAX_ENEMIES - 1
    LDA #$00
-
    STA vs_on, x
    STA vs_exp, x
    DEX
    BPL -
    ; reset enemies array
    LDX #$00
reset_enemy_array
    LDA enemies, x
    CMP #$FF
    BEQ reset_enemy_array_completed
    LDA #sprite_enemy_killed ; every slot is full from the start: the ones without an
    STA enemies, x          ; enemy are "dead", invisible, ready for .f_summon
    TXA
    CLC
    ADC #ENEMY_ROW_SIZE
    TAX
    JMP reset_enemy_array
reset_enemy_array_completed
    LDA #$FF
    STA boss_slot
    LDA #$00
    STA boss_flash
    LDA current_room        ; the room of the active checkpoint is safe
    CMP checkpoint_room
    BNE +
    RTS
+
    ; use zero page accordingly to the currenet level
    LDA level_enemies       ; enemies table of the current level
    STA $FB
    LDA level_enemies+1
    STA $FC
    ; initialize array index to 0
    LDA #$00
    STA enemy_array_index
get_enemies_in_room
    ; ROOM
    LDY #$00
    LDA ($FB), y
    CMP current_room
    BEQ room_enemies_found
    BCS enemies_positioning_completed   ; rooms are in increasing order
    ; next room: pointer += 2 + number of enemies * 5
    INY
    LDA ($FB), y
    STA tmp_A
    ASL
    ASL
    ADC tmp_A               ; carry is clear
    ADC #$02
    ADC $FB
    STA $FB
    BCC get_enemies_in_room
    INC $FC
    BNE get_enemies_in_room ; always
room_enemies_found
    ; NUMBER OF ENEMIES
    INY
    LDA ($FB), y
    TAX
get_next_enemy
    DEX                     ; zero based index
    BMI enemies_positioning_completed
    JSR .f_get_enemy_array_index
    JSR .f_init_enemy
    JMP get_next_enemy
enemies_positioning_completed
    RTS

; enemy_array_index = X * ENEMY_ROW_SIZE (X * 4 + X), preserves A and X
.f_get_enemy_array_index
    STA tmp_A
    TXA
    ASL
    ASL
    STA enemy_array_index
    TXA
    CLC
    ADC enemy_array_index
    STA enemy_array_index
    LDA tmp_A
    RTS

; X = enemy slot, ($FB),Y+1 = enemy data in the level table
.f_init_enemy
    ; boss of the level (bit 7 of STRETCHED): not here any more if it is dead
    STY init_enemy_y
    INY
    INY
    INY
    INY
    INY
    LDA ($FB), y
    AND #%11000000
    BEQ ++
    AND #%01000000          ; or the one that opens the exit (bit 6)
    PHA
    BEQ +
    LDA exit_open
    JMP init_boss
+
    LDA doors_open
init_boss
    BEQ +
    PLA
    RTS
+
    PLA
    STA boss_gate
    STX boss_slot
++
    LDY init_enemy_y
    ; SPRITE #
    INY
    LDA ($FB), y
    STA enemy_sprite
    CMP #generator
    BNE +
    LDA generator_destroyed
    CMP #$01
    BNE +
    ; skip sprite
    INY
    INY
    INY
    INY
    INY
    RTS
+
    ; kind and movement state
    LDA enemy_sprite
    JSR .f_find_enemy_kind
    STA enemy_kind, x
    JSR .f_reset_slot

    LDA enemy_sprite
    JSR .f_store_enemy_data
    CLC
    ADC #$80
    STA vs_ptr, x
    ; SPRITE X
    INY
    LDA ($FB), y ; sprite X
    JSR .f_store_enemy_data
    STA vs_x, x
    ; SPRITE Y
    INY
    LDA ($FB), y ; sprite Y
    JSR .f_store_enemy_data
    STA vs_y, x
    ; SPRITE MSB
    INY
    LDA ($FB), y ; sprite MSB X
    JSR .f_store_enemy_data
    STA vs_msb, x
    ; SPRITE STRETCHED
    INY
    LDA ($FB), y
    AND #$01
    STA vs_exp, x
    ; Show it
    LDA #$01
    STA vs_on, x
    ; Enemy hits (from the kind table)
    STY tmp_Y
    LDY enemy_kind, x
    LDA kind_hits, y
    LDY tmp_Y
    JSR .f_store_enemy_data
    RTS

init_enemy_y
    !byte $00

; X = slot: movement and shots from the beginning
.f_reset_slot
    LDA #$00
    STA enemy_timer, x
    STA enemy_fire_t, x
    STA enemy_fire_n, x
    STA enemy_pattern, x
    STA enemy_angle, x
    STA en_xf, x
    STA en_yf, x
    STA en_vxl, x
    STA en_vxh, x
    STA en_vyl, x
    STA en_vyh, x
    RTS

; *****************************************************************************
; ** SUMMON: wake up one of the invisible slots of the room as a drone or a reaver,
; ** on the horns of the current enemy (enemy_x / msb / y). Nothing is added to memory:
; ** no slot left, or already SUMMON_MAX of a kind in the room = nobody comes.
; *****************************************************************************
SUMMON_MAX = 3
SUMMON_DX  = 12
SUMMON_DY  = 8              ; on its horns, as in the original; under a low ceiling
SUMMON_DY_LOW = 15          ; here (checked: free of walls for all the summoners)
.f_summon
    LDA #$00
    STA summon_n + KIND_DRONE
    STA summon_n + KIND_REAVER
    LDA #$FF
    STA summon_slot
    LDX #MAX_ENEMIES - 1
summon_count
    LDY slot_row, x
    LDA enemies, y
    CMP #sprite_enemy_killed
    BNE +
    STX summon_slot
    BEQ summon_count_next   ; always
+
    CMP #sprite_exposion_frame_1
    BCS summon_count_next   ; exploding
    LDY enemy_kind, x
    CPY #KIND_REAVER + 1
    BCS summon_count_next
    LDA summon_n, y
    CMP #SUMMON_MAX - 1
    BCS summon_none          ; this one is the last allowed
    ADC #$01
    STA summon_n, y
summon_count_next
    DEX
    BPL summon_count
    LDX summon_slot
    BPL +
summon_none
    RTS
+
    JSR .f_reset_slot
    LDA #$00
    STA vs_exp, x
    JSR .f_random
    ASL
    LDA #KIND_DRONE
    ADC #$00                ; or KIND_REAVER
    STA enemy_kind, x
    TAY
    LDA kind_sprite_inactive, y
    STA summon_sprite
    ORA #$80
    STA vs_ptr, x
    LDA kind_hits, y
    LDY slot_row, x
    STA enemies+4, y
    LDA enemy_x
    CLC
    ADC #SUMMON_DX
    STA new_x
    STA enemies+1, y
    STA vs_x, x
    LDA enemy_msb
    ADC #$00
    STA new_msb
    STA enemies+3, y
    STA vs_msb, x
    LDA enemy_y
    CLC
    ADC #SUMMON_DY
    STA new_y
    LDA enemy_kind, x       ; room for it over there?
    STA enemy_type
    LDA #DIR_UP
    STA move_dir
    JSR .f_enemy_box_blocked
    LDA new_y
    BCC +
    ADC #SUMMON_DY_LOW - SUMMON_DY - 1 ; (carry set)
+
    LDX summon_slot
    LDY slot_row, x
    STA enemies+2, y
    STA vs_y, x
    LDA summon_sprite
    STA enemies, y
    LDA #$01
    STA vs_on, x
    RTS
summon_n
    !byte $00, $00
summon_slot
    !byte $00
summon_sprite
    !byte $00

; A = sprite as written in the level table -> A = enemy kind
; preserves X and Y
.f_find_enemy_kind
    STY find_kind_save_y
    LDY #NUM_ENEMY_KINDS-1
-
    CMP kind_sprite_inactive, y
    BEQ +
    DEY
    BPL -
    LDY #KIND_DRONE ; unknown sprite: behave like a drone
+
    TYA
    LDY find_kind_save_y
    RTS

.f_store_enemy_data
    STY tmp_Y
    LDY enemy_array_index
    STA enemies, y
    INY
    STY enemy_array_index
    LDY tmp_Y
    RTS

;
; Movement model taken from the original game (see docs/claude/original-gml-analysis.md):
;   - appear: inactive sprite (drone eye closed, reaver front), at T_TURN the
;     active sprite turned to the hero, start moving at T_MOVE
;   - aim at the hero with a free angle (64 directions), move in a straight line
;     at the speed of the kind (8.8 fixed point, sub-pixel)
;   - bounce on solid chars and screen edges (invert the blocked component)
;   - re-aim every kind_reaim frames; if overlapping an enemy of the same kind,
;     randomize speed and direction a little (anti clumping)
;
; Frame budget: aiming (multiply / divide) runs only every kind_reaim frames;
; every frame only adds the velocity, and walls are checked only when the
; leading edge of the hitbox enters a new char cell.

; *****************************************************************************
; ** MAIN LOOP: called once per frame
; *****************************************************************************
.f_move_enemies
    LDA boss_flash          ; the boss flashes when it is hit
    BEQ +
    DEC boss_flash
    LSR                     ; odd = visible (also the last frame)
    LDA #$00
    ROL
    LDX boss_slot
    STA vs_on, x
+
    LDX #$00
    STX enemy_index
    STX aim_token
move_enemies_loop
    STX tmp_X               ; <-- start of the enemy row in "enemies"
    STX enemy_array_index
    LDA enemies, x
    BEQ move_enemies_end    ; $00: no more enemies
    CMP #$FF
    BEQ move_enemies_end    ; $FF: end of array
    STA enemy_sprite
    LDA enemies+1, x
    STA enemy_x
    LDA enemies+2, x
    STA enemy_y
    LDA enemies+3, x
    STA enemy_msb

    LDA enemy_sprite
    CMP #sprite_exposion_frame_1
    BCC +                   ; alive enemy
    CMP #sprite_enemy_killed
    BEQ move_enemies_next   ; dead, nothing to do
    JSR .f_exposion_animation
    JMP move_enemies_next
+
    JSR .f_update_enemy

move_enemies_next
    LDA tmp_X
    CLC
    ADC #ENEMY_ROW_SIZE
    TAX
    INC enemy_index
    JMP move_enemies_loop
move_enemies_end
    RTS

; Update one living enemy (enemy_index / tmp_X / enemy_xxx already set)
.f_update_enemy
    LDX enemy_index
    LDY enemy_kind, x
    STY enemy_type
    LDA kind_behaviour, y
    BNE +
    JMP .f_enemy_fire       ; BEH_STATIC
+
    CMP #BEH_PULSE
    BNE +
    JSR .f_enemy_fire
    JMP .f_enemy_pulse
+
    LDA enemy_timer, x
    CMP #T_MOVE
    BCS update_moving

    ; appear: "inactive" sprite (drone: eye closed, reaver: front) until T_TURN,
    ; then the active sprite turned to the hero, then it moves at T_MOVE
    INC enemy_timer, x
    CMP #T_TURN
    BEQ appear_turn
    RTS
appear_turn
    ; face the hero (left / right)
    LDA $D010
    AND #$01
    CMP enemy_msb
    BNE +                   ; different 9th bit decides
    LDA $D000
    CMP enemy_x
+
    BCC +
    LDA #DIR_RIGHT
    JMP .f_enemy_face
+
    LDA #DIR_LEFT
    JMP .f_enemy_face

update_moving
    ; aiming is the expensive part: only one enemy may aim per frame (aim_token),
    ; the others wait for the next frame
    BNE +                   ; tim == T_MOVE: first aim
    LDA aim_token
    BNE update_move_only    ; postponed: keep tim == T_MOVE
    INC aim_token
    JSR .f_enemy_aim
    JMP update_tick
+
    SEC
    SBC #T_MOVE
    CMP kind_reaim, y
    BCC update_tick
    LDA aim_token
    BNE update_tick         ; postponed to the next frame
    INC aim_token
    ; time to re-aim
    LDA #T_MOVE
    STA enemy_timer, x
    JSR .f_enemy_aim
    JSR .f_enemy_unclump
update_tick
    LDX enemy_index
    INC enemy_timer, x
update_move_only
    JSR .f_enemy_fire
    JMP .f_enemy_move
update_enemy_end
    RTS

; *****************************************************************************
; ** AIM: turn the enemy to the hero, at the speed of its kind
; *****************************************************************************
.f_enemy_aim
    JSR .f_aim_angle
    LDX enemy_index
    STA enemy_angle, x
    JMP .f_enemy_set_velocity

; A = angle (0..63, 0 = right, 16 = down) from the enemy to the hero
.f_aim_angle
    LDA #$00
    STA aim_oct
    ; dx = hero x - enemy x (9 bit, signed result)
    LDA $D010
    AND #$01
    STA aim_hi
    LDA $D000
    SEC
    SBC enemy_x
    STA aim_dx
    LDA aim_hi
    SBC enemy_msb
    STA aim_hi
    LDY enemy_type
    LDA aim_dx
    SEC
    SBC kind_aim_x, y
    STA aim_dx
    LDA aim_hi
    SBC #$00
    STA aim_hi
    BPL +
    LDA #$00                ; |dx|
    SEC
    SBC aim_dx
    STA aim_dx
    LDA #$00
    SBC aim_hi
    STA aim_hi
    LDA #AIM_XNEG
    STA aim_oct
+
    LSR aim_hi              ; |dx| / 2 -> 0..160
    ROR aim_dx
    ; dy = hero y - enemy y
    LDA enemy_y
    CLC
    ADC kind_aim_y, y
    STA aim_dy
    LDA $D001
    SEC
    SBC aim_dy
    BCS +
    EOR #$FF                ; |dy| (carry is clear: +1)
    ADC #$01
    TAX
    LDA aim_oct
    ORA #AIM_YNEG
    STA aim_oct
    TXA
+
    LSR                     ; |dy| / 2 -> 0..100
    STA aim_dy
    ; steep (|dy| > |dx|): swap so that aim_dx = max, aim_dy = min
    CMP aim_dx
    BCC +
    BEQ +
    LDX aim_dx
    STA aim_dx
    STX aim_dy
    LDA aim_oct
    ORA #AIM_STEEP
    STA aim_oct
+
    LDA aim_dx
    BEQ aim_angle_ready     ; on the hero: angle 0
    BPL +
    LSR aim_dx              ; keep max < 128 for the division
    LSR aim_dy
+
    ; aim_q = min * 32 / max (5 bit fraction)
    LDA aim_dy
    STA aim_num
    LDA #$00
    STA aim_q
    LDX #$05
-
    ASL aim_num
    ASL aim_q
    LDA aim_num
    CMP aim_dx
    BCC +
    SBC aim_dx
    STA aim_num
    INC aim_q
+
    DEX
    BNE -
    LDY aim_q
    LDA atan_tab, y         ; 0..8 = 0..45 degrees
aim_angle_ready
    STA aim_t
    ; unfold the octant
    LDA aim_oct
    AND #AIM_STEEP
    BEQ +
    LDA #16
    SEC
    SBC aim_t
    STA aim_t
+
    LDA aim_oct
    AND #AIM_XNEG
    BEQ +
    LDA #32
    SEC
    SBC aim_t
    STA aim_t
+
    LDA aim_oct
    AND #AIM_YNEG
    BEQ +
    LDA #64
    SEC
    SBC aim_t
    STA aim_t
+
    LDA aim_t
    AND #63
    RTS

; Velocity from enemy_angle[slot] and the kind speed (vel_lo / vel_hi tables),
; then face the sprite. vy(angle) = vx(angle - 16)
.f_enemy_set_velocity
    LDX enemy_index
    LDY enemy_type
    LDA kind_vel_base, y
    STA aim_t
    ORA enemy_angle, x
    TAY
    LDA vel_lo, y
    STA en_vxl, x
    LDA vel_hi, y
    STA en_vxh, x
    LDA enemy_angle, x
    SEC
    SBC #16
    AND #63
    ORA aim_t
    TAY
    LDA vel_lo, y
    STA en_vyl, x
    LDA vel_hi, y
    STA en_vyh, x
    ; fall through

; Face left / right according to the sign of vx
.f_enemy_face_vx
    LDX enemy_index
    LDA en_vxh, x
    BMI +
    LDA #DIR_RIGHT
    JMP .f_enemy_face
+
    LDA #DIR_LEFT
    JMP .f_enemy_face

; If an enemy of the same kind in a lower slot overlaps this one,
; randomize speed and direction a little so they do not move as one
.f_enemy_unclump
    LDX #$00
unclump_loop
    CPX enemy_index
    BCS unclump_end
    LDA enemy_kind, x
    CMP enemy_type
    BNE unclump_next
    LDY slot_row, x
    LDA enemies, y
    CMP #sprite_exposion_frame_1
    BCS unclump_next        ; exploding / dead
    LDA enemies+3, y
    CMP enemy_msb
    BNE unclump_next
    LDA enemies+1, y
    SEC
    SBC enemy_x
    BCS +
    EOR #$FF
    ADC #$01
+
    CMP #16
    BCS unclump_next
    LDA enemies+2, y
    SEC
    SBC enemy_y
    BCS +
    EOR #$FF
    ADC #$01
+
    CMP #16
    BCC unclump_do
unclump_next
    INX
    JMP unclump_loop
unclump_end
    RTS
unclump_do
    ; direction +- a few steps
    JSR .f_random
    LDY enemy_type
    AND kind_jit_mask, y
    SEC
    SBC kind_jit_off, y
    LDX enemy_index
    CLC
    ADC enemy_angle, x
    AND #63
    STA enemy_angle, x
    JSR .f_enemy_set_velocity
    ; speed x 1/2 or x 3/4 (shifts only)
    LDX enemy_index
    JSR .f_random
    LSR
    BCS unclump_3_4
    ; x 1/2
    LDA en_vxh, x
    CMP #$80
    ROR en_vxh, x
    ROR en_vxl, x
    LDA en_vyh, x
    CMP #$80
    ROR en_vyh, x
    ROR en_vyl, x
    RTS
unclump_3_4
    ; v = v - v/4
    LDA en_vxh, x
    STA tmp_vel_hi
    LDA en_vxl, x
    STA tmp_vel_lo
    JSR .f_quarter
    LDA en_vxl, x
    SEC
    SBC tmp_vel_lo
    STA en_vxl, x
    LDA en_vxh, x
    SBC tmp_vel_hi
    STA en_vxh, x
    LDA en_vyh, x
    STA tmp_vel_hi
    LDA en_vyl, x
    STA tmp_vel_lo
    JSR .f_quarter
    LDA en_vyl, x
    SEC
    SBC tmp_vel_lo
    STA en_vyl, x
    LDA en_vyh, x
    SBC tmp_vel_hi
    STA en_vyh, x
    RTS

; tmp_vel_hi:tmp_vel_lo = tmp_vel_hi:tmp_vel_lo / 4 (signed). Preserves X
.f_quarter
    LDA tmp_vel_hi
    CMP #$80
    ROR
    ROR tmp_vel_lo
    CMP #$80
    ROR
    ROR tmp_vel_lo
    STA tmp_vel_hi
    RTS

; *****************************************************************************
; ** PULSE (generator): still, its two pictures alternate and the lightning around
; ** it changes. Its shots: .f_fire_generator (src/eshot.asm)
; *****************************************************************************
.f_enemy_pulse
    LDX enemy_index
    INC enemy_timer, x
    LDA enemy_timer, x
    CMP #GEN_PICTURE_FRAMES
    BCC pulse_end
    LDA #$00
    STA enemy_timer, x
    ; the other picture
    LDA vs_ptr, x
    EOR #($80 + generator) XOR ($80 + generator_2)
    STA vs_ptr, x
    CMP #$80 + generator
    BNE pulse_end
    ; every two pictures the sparks change
    JMP .f_gen_sparks
pulse_end
    RTS

; Lightning around the generator (enemy_x / msb / y), only on empty cells or cells
; that already hold a spark: at every point a bolt, its mirror or nothing, at random
.f_gen_sparks
    LDA #$01
    BNE +                   ; always
; The generator is gone: take the sparks away
.f_gen_sparks_off
    LDA #$00
+
    STA spark_on
    JSR .f_enemy_base_row_column
    STX spark_r0
    STY spark_c0
    LDX #SPARK_POINTS-1
spark_loop
    STX spark_i
    LDA spark_r0
    CLC
    ADC spark_dr, x
    CMP #25
    BCS spark_next
    TAY
    LDA ScreenRAMRowTableLow, y
    STA $FD
    LDA ScreenRAMRowTableHigh, y
    STA $FE
    LDA spark_c0
    CLC
    ADC spark_dc, x
    CMP #40
    BCS spark_next
    TAY
    LDA ($FD), y
    CMP #empty
    BEQ +
    CMP #SPARK_FIRST
    BCC spark_next
    CMP #SPARK_FIRST+SPARK_FRAMES
    BCS spark_next
+
    LDX #empty
    LDA spark_on
    BEQ +
    JSR .f_random
    AND #$03                ; 0, 1 = nothing, 2, 3 = the two bolts
    CMP #$02
    BCC +
    ADC #SPARK_FIRST - 3    ; (carry set)
    TAX
+
    TXA
    STA ($FD), y
spark_next
    LDX spark_i
    DEX
    BPL spark_loop
    RTS

; Row / column of the enemy base position (enemy_x / enemy_msb / enemy_y),
; same result as .f_get_enemy_sprite_row_column but independent from the
; sprite registers. Out: X = row, Y = column
.f_enemy_base_row_column
    LDA enemy_x
    STA new_x
    LDA enemy_msb
    STA new_msb
    LDA enemy_y
    STA new_y
    LDA #$00
    JSR .f_y_to_row
    PHA
    LDA #$00
    JSR .f_x_to_column
    TAY
    PLA
    TAX
    RTS

; 8 bit galois LFSR -> A
.f_random
    LDA rnd_seed
    ASL
    BCC +
    EOR #$1D
+
    STA rnd_seed
    RTS

; *****************************************************************************
; ** MOVE: add the velocity, bounce on walls
; *****************************************************************************
.f_enemy_move
    LDX enemy_index
    ; ---------- X ----------
    LDA en_vxl, x
    ORA en_vxh, x
    BNE +
    JMP move_y
+
    LDA en_xf, x
    CLC
    ADC en_vxl, x
    STA new_frac
    LDA enemy_x
    ADC en_vxh, x
    STA new_x
    LDA en_vxh, x           ; sign extension into the 9th bit (keeps carry)
    AND #$80
    BEQ +
    LDA #$FF
+
    ADC enemy_msb
    STA new_msb
    LDA new_x
    SEC
    SBC enemy_x
    BEQ x_frac_only         ; same pixel
    STA move_d
    LDA enemy_y
    STA new_y
    LDY enemy_type
    LDA en_vxh, x
    BMI x_left
    ; right: does the right edge enter a new column?
    LDA enemy_x
    CLC
    ADC kind_box_x1, y
    AND #$07
    CLC
    ADC move_d
    CMP #$08
    BCC x_commit
    LDA #DIR_RIGHT
    JMP x_check
x_left
    LDA enemy_x
    CLC
    ADC kind_box_x0, y
    AND #$07
    CLC
    ADC move_d              ; move_d < 0: carry clear = crossed
    BCS x_commit
    LDA #DIR_LEFT
x_check
    STA move_dir
    JSR .f_enemy_box_blocked
    BCC x_commit
    ; bounce: vx = -vx
    LDX enemy_index
    LDA #$00
    SEC
    SBC en_vxl, x
    STA en_vxl, x
    LDA #$00
    SBC en_vxh, x
    STA en_vxh, x
    JSR .f_enemy_face_vx
    JMP move_y
x_commit
    LDX enemy_index
    LDA new_frac
    STA en_xf, x
    LDA new_x
    STA enemy_x
    LDA new_msb
    STA enemy_msb
    JSR .f_enemy_write_x
    JMP move_y
x_frac_only
    LDA new_frac
    STA en_xf, x

move_y
    ; ---------- Y ----------
    LDX enemy_index
    LDA en_vyl, x
    ORA en_vyh, x
    BNE +
    RTS
+
    LDA en_yf, x
    CLC
    ADC en_vyl, x
    STA new_frac
    LDA enemy_y
    ADC en_vyh, x
    STA new_y
    SEC
    SBC enemy_y
    BEQ y_frac_only
    STA move_d
    LDA enemy_x
    STA new_x
    LDA enemy_msb
    STA new_msb
    LDY enemy_type
    LDA en_vyh, x
    BMI y_up
    ; down: does the bottom edge enter a new row? (rows start at y = 50: +6 mod 8)
    LDA enemy_y
    CLC
    ADC kind_box_y1, y
    CLC
    ADC #$06
    AND #$07
    CLC
    ADC move_d
    CMP #$08
    BCC y_commit
    LDA #DIR_DOWN
    JMP y_check
y_up
    LDA enemy_y
    CLC
    ADC kind_box_y0, y
    CLC
    ADC #$06
    AND #$07
    CLC
    ADC move_d
    BCS y_commit
    LDA #DIR_UP
y_check
    STA move_dir
    JSR .f_enemy_box_blocked
    BCC y_commit
    ; bounce: vy = -vy
    LDX enemy_index
    LDA #$00
    SEC
    SBC en_vyl, x
    STA en_vyl, x
    LDA #$00
    SBC en_vyh, x
    STA en_vyh, x
    RTS
y_commit
    LDX enemy_index
    LDA new_frac
    STA en_yf, x
    LDA new_y
    STA enemy_y
    JMP .f_enemy_write_y
y_frac_only
    LDA new_frac
    STA en_yf, x
move_end
    RTS

; Write enemy_x / enemy_msb to the virtual sprite and the enemies array
.f_enemy_write_x
    LDY enemy_index
    LDX tmp_X
    LDA enemy_x
    STA vs_x, y
    STA enemies+1, x
    LDA enemy_msb
    STA vs_msb, y
    STA enemies+3, x
    RTS

; Write enemy_y to the virtual sprite and the enemies array
.f_enemy_write_y
    LDY enemy_index
    LDX tmp_X
    LDA enemy_y
    STA vs_y, y
    STA enemies+2, x
    RTS

; *****************************************************************************
; ** WALLS: is the leading edge (move_dir) of the hitbox at new_x/new_msb/new_y
; ** on a solid char or out of the screen? Out: carry set = blocked
; *****************************************************************************
box_out
    SEC
    RTS
.f_enemy_box_blocked
    LDY enemy_type
    LDA move_dir
    CMP #DIR_UP
    BCS box_vertical
    ; horizontal move: column of the leading edge, rows r0..r1
    CMP #DIR_LEFT
    BNE +
    LDA kind_box_x0, y
    JMP ++
+
    LDA kind_box_x1, y
++
    JSR .f_x_to_column
    BCS box_out
    STA check_col
    LDA kind_box_y0, y
    JSR .f_y_to_row
    BCS box_out
    STA check_row
    LDA kind_box_y1, y
    JSR .f_y_to_row
    BCS box_out
    STA check_r1
box_h_loop
    LDX check_row
    LDA ScreenRAMRowTableLow, x
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    STA $FE
    LDY check_col
    LDA ($FD), y
    TAX
    LDA char_attr, x
    AND #ATTR_SOLID_ENEMY
    BNE box_out
    LDA check_row
    INC check_row
    CMP check_r1
    BCC box_h_loop          ; check_row was < r1
    CLC
    RTS

box_vertical
    ; vertical move: row of the leading edge, columns c0..c1
    BNE +
    LDA kind_box_y0, y      ; DIR_UP
    JMP ++
+
    LDA kind_box_y1, y      ; DIR_DOWN
++
    JSR .f_y_to_row
    BCS box_out2
    TAX
    LDA ScreenRAMRowTableLow, x
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    STA $FE
    LDA kind_box_x1, y
    JSR .f_x_to_column
    BCS box_out2
    STA check_c1
    LDA kind_box_x0, y
    JSR .f_x_to_column
    BCS box_out2
    TAY
box_v_loop
    LDA ($FD), y
    TAX
    LDA char_attr, x
    AND #ATTR_SOLID_ENEMY
    BNE box_out2
    CPY check_c1
    INY
    BCC box_v_loop          ; Y was < c1
    CLC
    RTS
box_out2
    SEC
    RTS

; A = char -> carry set if enemies cannot cross it (see char_attr)
; clobbers X
.f_is_solid_for_enemy
    TAX
    LDA char_attr, x
    AND #ATTR_SOLID_ENEMY
    CMP #$01                ; carry set if the flag is on
    RTS

; A = x offset inside the sprite -> A = screen column of new_x + A
; carry set = outside the screen. Preserves Y.
.f_x_to_column
    CLC
    ADC new_x
    STA calc_lo
    LDA new_msb
    ADC #$00
    STA calc_hi
    LDA calc_lo
    SEC
    SBC border_width_x
    STA calc_lo
    LDA calc_hi
    SBC #$00
    BMI +                   ; left of the screen
    LSR                     ; 9th bit -> carry
    LDA calc_lo
    ROR
    LSR
    LSR
    CMP #40                 ; carry set if column >= 40
    RTS
+
    SEC
    RTS

; A = y offset inside the sprite -> A = screen row of new_y + A
; carry set = outside the screen. Preserves Y.
.f_y_to_row
    CLC
    ADC new_y
    BCS +                   ; below the screen
    SEC
    SBC border_width_y
    BCC +                   ; above the screen
    LSR
    LSR
    LSR
    CMP #25                 ; carry set if row >= 25
    RTS
+
    SEC
    RTS

; A = direction: show the left / right sprite of the current kind
.f_enemy_face
    LDY enemy_type
    CMP #DIR_LEFT
    BNE +
    LDA kind_sprite_left, y
    JMP ++
+
    CMP #DIR_RIGHT
    BNE +++
    LDA kind_sprite_right, y
++
    CMP enemy_sprite
    BEQ +++
    STA enemy_sprite
    JSR .f_update_enemy_sprite
+++
    RTS

; A new sprite (use enemy_index to determinate di sprite index)
; enemy_array_index start of enemy array row
.f_update_enemy_sprite
    ; update sprite
    STA tmp_A
    CLC
    ADC #$80
    LDX enemy_index
    STA vs_ptr, x
    ; update sprite in enemy array
    LDA tmp_A
    LDX enemy_array_index
    STA enemies, x
    LDX tmp_X
    RTS

; Row / column of enemy_x / enemy_msb / enemy_y (not clipped to the screen).
; Out: X = row, Y = column
.f_get_enemy_sprite_row_column
    LDA enemy_x
    SEC
    SBC border_width_x
    TAX
    LDA enemy_msb
    SBC #$00
    LSR                     ; 9th bit -> carry
    TXA
    ROR
    LSR
    LSR
    TAY
    LDA enemy_y
    SEC
    SBC border_width_y
    BCC +
    LSR
    LSR
    LSR
    TAX
    RTS
+
    LSR                     ; partly above the screen: negative row ($FF = -1)
    LSR
    LSR
    ORA #%11100000
    TAX
    RTS

.f_exposion_animation
    LDY enemy_sprite
    INY
    TYA ; new explosion frame
    CMP #sprite_enemy_killed
    BNE +
    STA tmp_A
    LDY enemy_index
    LDA #$00
    STA vs_on, y
    LDA tmp_A
    JMP ++
+
    ; update sprite and return
    JSR .f_update_enemy_sprite
++
    LDX tmp_X
    STA enemies, x
    LDY tmp_Y
    RTS

; *****************************************************************************
; ** ENEMY KINDS
; ** One column per kind. To change how an enemy behaves edit these tables.
; *****************************************************************************

KIND_DRONE     = 0
KIND_REAVER    = 1           ; drone and reaver must be 0 and 1 (.f_summon)
KIND_CRUSHER   = 2
KIND_HUNTER    = 3
KIND_GENERATOR = 4
KIND_SUMMONER  = 5
KIND_ANNIHILATOR = 6
NUM_ENEMY_KINDS = 7

;                     DRONE            REAVER           CRUSHER           HUNTER           GENERATOR   SUMMONER   ANNIHILATOR (expanded)
kind_sprite_inactive
    !byte             drone_inactive,  reaver_inactive, crusher_inactive, hunter_inactive, generator,  summoner,  annihilator_inactive
kind_sprite_left
    !byte             drone_left,      reaver_left,     crusher_left,     hunter_left,     generator,  summoner,  annihilator_left
kind_sprite_right
    !byte             drone_right,     reaver_right,    crusher_right,    hunter_right,    generator,  summoner,  annihilator_right
; hits to destroy (original v6, Normal difficulty)
kind_hits
    !byte             $02,             $04,             $08,              $10,             $20,        $10,  $40
; speed in pixels per frame = original speed * 0.8 (40 -> 50 fps).
; The velocity tables at the end are generated from these values.
SPEED_DRONE   = 0.80
SPEED_REAVER  = 1.60        ; the annihilator too
SPEED_CRUSHER = 1.76
SPEED_HUNTER  = 1.44
; start of each kind in vel_lo / vel_hi (only moving kinds, max 4)
kind_vel_base
    !byte             0,               64,              128,              192,             0,          0,  64
; frames between two aims (original steps * 1.25)
kind_reaim
    !byte             100,             25,              70,               85,              0,          0,  100
kind_behaviour
    !byte             BEH_HOMING,      BEH_HOMING,      BEH_HOMING,       BEH_HOMING,      BEH_PULSE,  BEH_STATIC,  BEH_HOMING
; anti clumping: angle += (random & mask) - off, then speed x 1/2 or x 3/4
kind_jit_mask
    !byte             4,               2,               2,                2,               0,          0,  0
kind_jit_off
    !byte             2,               1,               1,                1,               0,          0,  0
; hitbox used against walls, in pixels inside the 24x21 sprite (first / last pixel)
kind_box_x0
    !byte             $04,             $03,             $04,              $02,             $00,        $00,  $08
kind_box_x1
    !byte             $13,             $14,             $13,              $15,             $17,        $17,  $27
kind_box_y0
    !byte             $03,             $03,             $03,              $00,             $00,        $00,  $04
kind_box_y1
    !byte             $12,             $12,             $12,              $14,             $14,        $14,  $23

; from the corner of the sprite to the point that aims: its center for the big ones
kind_aim_x
    !byte             0,               0,               0,                0,               12,          12,  12
kind_aim_y
    !byte             0,               0,               0,                0,               10,          18,  10

BOSS_FLASH = 7              ; frames of flashing after a hit (odd: it ends visible)

; behaviours
BEH_STATIC = 0
BEH_HOMING = 1              ; aim / straight line / bounce / re-aim
BEH_PULSE  = 2              ; still, two pictures and lightning (generator)

; frames of each picture of the generator (original: 4 at 40 fps)
GEN_PICTURE_FRAMES = 5

; sparks: chars SPARK_FIRST.. (lightning bolts, main.asm)
SPARK_FIRST  = char_spark_1
SPARK_FRAMES = 2            ; variants
; points, in chars from the cell of the top left corner of the expanded sprite: all
; around the sphere, but the middle of the two sides is free: it shoots from there
spark_dr
    !byte -1 & $FF, -1 & $FF,  0,  0,  5,  5,  6,  6
SPARK_POINTS = * - spark_dr
spark_dc
    !byte  2,  4,  0,  6,  0,  6,  2,  4

; appear animation and start of the movement (frames)
T_TURN      = 39             ; turn to the hero (original: step 31 of 40)
T_MOVE      = 50             ; aim and start moving (original: step 40)

; aim octant flags
AIM_STEEP = %00000001
AIM_XNEG  = %00000010
AIM_YNEG  = %00000100

; start of each slot row in "enemies"
slot_row
    !for i, 0, MAX_ENEMIES - 1 { !byte i * ENEMY_ROW_SIZE }

; atan in the first octant: q = min*32/max -> 0..8 (steps of 360/64 degrees)
atan_tab
    !byte $00, $00, $01, $01, $01, $02, $02, $02, $03, $03, $03, $04, $04, $04, $04, $05
    !byte $05, $05, $05, $06, $06, $06, $06, $06, $07, $07, $07, $07, $07, $08, $08, $08

; vx in 8.8 fixed point for every moving kind and angle (64 directions):
; vel[kind_vel_base + angle] = speed * cos(angle * 360 / 64)
PI = 4.0 * arctan(1.0)
!macro vel_part .speed, .high {
    !for .a, 0, 63 {
        !set .v = int(.speed * 256.0 * cos(float(.a) * 2.0 * PI / 64.0))
        !if .high {
            !byte >.v
        } else {
            !byte <.v
        }
    }
}
vel_lo
    +vel_part SPEED_DRONE, 0
    +vel_part SPEED_REAVER, 0
    +vel_part SPEED_CRUSHER, 0
    +vel_part SPEED_HUNTER, 0
vel_hi
    +vel_part SPEED_DRONE, 1
    +vel_part SPEED_REAVER, 1
    +vel_part SPEED_CRUSHER, 1
    +vel_part SPEED_HUNTER, 1
