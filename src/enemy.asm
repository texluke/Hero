; *****************************************************************************
; ** ENEMIES
; **
; ** Every enemy slot (0..5 -> hardware sprites 2..7) has:
; **   - a 5 byte row in "enemies"  : SPRITE, X, Y, MSB, HITS  (shared with bullet.asm)
; **   - enemy_kind,  slot          : index in the ENEMY KINDS tables below
; **   - enemy_dir,   slot          : current direction (DIR_xxx), used by patrols
; **   - enemy_timer, slot          : frames left before the next step
; **
; ** Behaviour of every kind is defined only by the tables at the end of this
; ** file: to change how an enemy moves, change its line in the tables.
; *****************************************************************************

.f_position_enemies
    ; disable enemies sprite
    LDA $D015
    AND #%00000011
    STA $D015
    ; reset MSB for all enemies
    LDA $D010
    AND #%00000011
    STA $D010
    ; reset streatched for all enemied
    LDA $D01D
    AND #%00000011
    STA $D01D
    STA $D017
    ; reset enemies array
    LDX #$00
reset_enemy_array
    LDA enemies, x
    CMP #$FF
    BEQ reset_enemy_array_completed
    LDA #$00
    STA enemies, x
    TXA
    CLC
    ADC #ENEMY_ROW_SIZE
    TAX
    JMP reset_enemy_array
reset_enemy_array_completed
    ; use zero page accordingly to the currenet level
    LDA #<enemies_level_1
    STA $FB; Zero page
    LDA #>enemies_level_1
    STA $FC; Zero page
    LDY #$FF
    ; initialize array index to 0
    LDA #$00
    STA enemy_array_index
get_enemies_in_room
    INY
    ; ROOM
    LDA ($FB), y
    CMP current_room
    BNE skip_to_next_room
    ; NUMBER OF ENEMIES
    INY
    LDA ($FB),y
    TAX
    CPX #$00
    BEQ skip_enemies_in_room
    DEX ; use zero based index (CPX #$FF)
get_next_enemy
    CPX #$FF
    BEQ enemies_positioning_completed
    JSR .f_get_enemy_array_index
    JSR .f_init_enemy
    DEX
    JMP get_next_enemy
skip_to_next_room
    BCS enemies_positioning_completed
    INY
    LDA ($FB), y ; number of enemies
    TAX
skip_enemies_in_room
    CPX #$00
    BEQ get_enemies_in_room
    INY ; sprite
    INY ; x
    INY ; y
    INY ; msb x
    INY ; streatched
    DEX
    JMP skip_enemies_in_room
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
    LDA #DIR_NONE
    STA enemy_dir, x
    STA enemy_timer, x

    LDA enemy_sprite
    JSR .f_store_enemy_data
    CLC
    ADC #$80
    STA $07FA, x  ; start from sprite 3, $07FA, X: 1-> N
    ; Calculate sprite coordinate registry offset
    STX tmp_X
    TXA
    ASL ; multiply * 2
    TAX
    ; SPRITE X
    INY
    LDA ($FB), y ; sprite X
    JSR .f_store_enemy_data
    ; D004, D006, D008, D00A, D00C, D00D
    STA $D004, x
    ; SPRITE Y
    INY
    LDA ($FB), y ; sprite Y
    JSR .f_store_enemy_data
    ; D005, D007, D009, D00B, D00D, D00F
    STA $D005, x
    LDX tmp_X ; restore enemy slot
    ; SPRITE MSB
    INY
    LDA ($FB), y ; sprite MSB X
    JSR .f_store_enemy_data
    CMP #$00
    BEQ no_msb
    LDA $D010
    ORA enemies_sprite_mask, x
    STA $D010
no_msb
    ; SPRITE STRETCHED
    INY
    LDA ($FB), y
    CMP #$00
    BEQ no_stretched
    LDA $D01D
    ORA enemies_sprite_mask, x
    STA $D01D
    LDA $D017
    ORA enemies_sprite_mask, x
    STA $D017
no_stretched
    ; Enable sprite
    LDA $D015
    ORA enemies_sprite_mask, x
    STA $D015
    ; Enemy hits (from the kind table)
    STY tmp_Y
    LDY enemy_kind, x
    LDA kind_hits, y
    LDY tmp_Y
    JSR .f_store_enemy_data
    RTS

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

; *****************************************************************************
; ** MAIN LOOP: called once per frame
; *****************************************************************************
.f_move_enemies
    ; wait "enemy_activation_wait" frames to activate enemies
    LDX enemy_activation_wait
    CPX #$FF
    BEQ +
    DEC enemy_activation_wait
+
    ; hero position is the same for every enemy: compute it once
    JSR .f_get_hero_sprite_row_column
    STX hero_row
    STY hero_column

    LDX #$00
    STX enemy_index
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
    BEQ update_enemy_end    ; BEH_STATIC

    ; speed: move only once every (kind_speed + 1) frames
    LDA enemy_timer, x
    BEQ +
    DEC enemy_timer, x
    RTS
+
    LDA kind_speed, y
    STA enemy_timer, x

    ; enemy position in rows / columns
    LDA enemy_index
    JSR .f_get_enemy_sprite_row_column
    STX enemy_row
    STY enemy_column

    ; not yet activated?
    LDY enemy_type
    LDA enemy_sprite
    CMP kind_sprite_inactive, y
    BNE +
    JMP .f_activate_enemy
+
    ; jump to the behaviour routine (RTS trick: push address-1)
    LDA kind_behaviour, y
    TAY
    LDA behaviour_hi, y
    PHA
    LDA behaviour_lo, y
    PHA
update_enemy_end
    RTS

.f_activate_enemy
    LDA enemy_activation_wait
    CMP #$FF
    BNE +
    ; face the hero
    JSR .f_dir_toward_hero_x
    BNE ++
    LDA #DIR_RIGHT          ; same column: pick right
++
    LDX enemy_index
    STA enemy_dir, x
    JMP .f_enemy_face
+
    RTS

; *****************************************************************************
; ** BEHAVIOURS
; ** In: enemy_row/column, hero_row/column, enemy_index, enemy_type
; *****************************************************************************

; Head straight for the hero, one step on each axis (drone, reaver)
.b_chase
    JSR .f_dir_toward_hero_x
    JSR .f_enemy_try_move
    JSR .f_dir_toward_hero_y
    JSR .f_enemy_try_move
    RTS

; Move on the axis where the hero is farther; if blocked try the other one,
; if still blocked slide along the wall (hunter)
.b_hunt
    ; distance x
    LDA hero_column
    SEC
    SBC enemy_column
    BCS +
    EOR #$FF
    ADC #$01
+
    STA dist_x
    ; distance y
    LDA hero_row
    SEC
    SBC enemy_row
    BCS +
    EOR #$FF
    ADC #$01
+
    CMP dist_x
    BCC hunt_x_first        ; dist_y < dist_x
    ; vertical first
    JSR .f_dir_toward_hero_y
    JSR .f_enemy_try_move
    BCC hunt_end
    JSR .f_dir_toward_hero_x
    JSR .f_enemy_try_move
    BCC hunt_end
    ; slide left / right
    LDA #DIR_LEFT
    JSR .f_enemy_try_move
    BCC hunt_end
    LDA #DIR_RIGHT
    JMP .f_enemy_try_move
hunt_x_first
    JSR .f_dir_toward_hero_x
    JSR .f_enemy_try_move
    BCC hunt_end
    JSR .f_dir_toward_hero_y
    JSR .f_enemy_try_move
    BCC hunt_end
    ; slide up / down
    LDA #DIR_UP
    JSR .f_enemy_try_move
    BCC hunt_end
    LDA #DIR_DOWN
    JMP .f_enemy_try_move
hunt_end
    RTS

; Walk left / right, turn around on walls (crusher)
.b_patrol_h
    LDX enemy_index
    LDA enemy_dir, x
    CMP #DIR_UP
    BCC +                   ; already horizontal
    LDA #DIR_RIGHT
    STA enemy_dir, x
+
    JMP .f_patrol_step

; Walk up / down, turn around on walls
.b_patrol_v
    LDX enemy_index
    LDA enemy_dir, x
    CMP #DIR_UP
    BCS +                   ; already vertical
    JSR .f_dir_toward_hero_y
    BNE ++
    LDA #DIR_DOWN
++
    LDX enemy_index
    STA enemy_dir, x
+
    ; fall through

.f_patrol_step
    LDX enemy_index
    LDA enemy_dir, x
    JSR .f_enemy_try_move
    BCC +
    ; blocked: turn around (move on the next step)
    LDX enemy_index
    LDY enemy_dir, x
    LDA dir_opposite, y
    STA enemy_dir, x
    JSR .f_enemy_face
+
    RTS

; *****************************************************************************
; ** MOVEMENT PRIMITIVES
; *****************************************************************************

; A = DIR_LEFT / DIR_RIGHT / DIR_NONE (Z flag set when none)
.f_dir_toward_hero_x
    LDA hero_column
    CMP enemy_column
    BEQ ++
    BCC +
    LDA #DIR_RIGHT
    RTS
+
    LDA #DIR_LEFT
    RTS
++
    LDA #DIR_NONE
    RTS

; A = DIR_UP / DIR_DOWN / DIR_NONE (Z flag set when none)
.f_dir_toward_hero_y
    LDA hero_row
    CMP enemy_row
    BEQ ++
    BCC +
    LDA #DIR_DOWN
    RTS
+
    LDA #DIR_UP
    RTS
++
    LDA #DIR_NONE
    RTS

; Try to move the current enemy one pixel in direction A
; Out: carry clear = moved, carry set = blocked (or DIR_NONE)
.f_enemy_try_move
    STA move_dir
    CMP #DIR_NONE
    BEQ enemy_blocked
    JSR .f_enemy_check_wall
    BCS enemy_blocked
    LDA move_dir
    JSR .f_enemy_face
    LDX move_dir
    LDA dir_dx, x
    BEQ +
    JSR .f_enemy_step_x
+
    LDX move_dir
    LDA dir_dy, x
    BEQ +
    JSR .f_enemy_step_y
+
    CLC
    RTS
enemy_blocked
    SEC
    RTS

; Check the chars touched by the leading edge of the enemy hitbox
; after one step in move_dir.
; Out: carry set = blocked (solid char or out of screen)
.f_enemy_check_wall
    ; position after the step
    LDX move_dir
    LDA enemy_y
    CLC
    ADC dir_dy, x
    STA new_y
    LDA dir_dx, x
    BMI +
    CLC                     ; dx = 0 / +1
    ADC enemy_x
    STA new_x
    LDA enemy_msb
    ADC #$00
    STA new_msb
    JMP ++
+
    LDA enemy_x             ; dx = -1
    SEC
    SBC #$01
    STA new_x
    LDA enemy_msb
    SBC #$00
    STA new_msb
++
    ; hitbox -> columns c0..c1, rows r0..r1
    LDY enemy_type
    LDA kind_box_x0, y
    JSR .f_x_to_column
    BCS enemy_blocked
    STA check_c0
    LDA kind_box_x1, y
    JSR .f_x_to_column
    BCS enemy_blocked
    STA check_c1
    LDA kind_box_y0, y
    JSR .f_y_to_row
    BCS enemy_blocked
    STA check_r0
    LDA kind_box_y1, y
    JSR .f_y_to_row
    BCS enemy_blocked
    STA check_r1
    ; keep only the leading edge
    LDA move_dir
    CMP #DIR_LEFT
    BNE +
    LDA check_c0
    STA check_c1
    JMP check_edge
+
    CMP #DIR_RIGHT
    BNE +
    LDA check_c1
    STA check_c0
    JMP check_edge
+
    CMP #DIR_UP
    BNE +
    LDA check_r0
    STA check_r1
    JMP check_edge
+
    LDA check_r1            ; DIR_DOWN
    STA check_r0
check_edge
    LDA check_r0
    STA check_row
check_edge_row
    LDA check_c0
    STA check_col
check_edge_cell
    LDX check_row
    LDY check_col
    JSR .f_get_char
    JSR .f_is_solid_for_enemy
    BCS wall_found
    LDA check_col
    CMP check_c1
    INC check_col
    BCC check_edge_cell     ; check_col was < c1
    LDA check_row
    CMP check_r1
    INC check_row
    BCC check_edge_row      ; check_row was < r1
    CLC
    RTS
wall_found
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

; A = $01 (right) / $FF (left): move 1 pixel, handles the 9th bit (MSB)
.f_enemy_step_x
    CMP #$01
    BEQ +
    ; left
    LDA enemy_x
    SEC
    SBC #$01
    STA enemy_x
    BCS ++
    LDA #$00                ; 256 -> 255
    STA enemy_msb
    JMP ++
+
    ; right
    INC enemy_x
    BNE ++
    LDA #$01                ; 255 -> 256
    STA enemy_msb
++
    ; sprite register
    LDA enemy_index
    ASL
    TAY
    LDA enemy_x
    STA $D004, y
    ; MSB register
    LDY enemy_index
    LDA $D010
    AND enemies_sprite_clear_mask, y
    LDX enemy_msb
    BEQ +
    ORA enemies_sprite_mask, y
+
    STA $D010
    ; enemies array
    LDX tmp_X
    LDA enemy_x
    STA enemies+1, x
    LDA enemy_msb
    STA enemies+3, x
    RTS

; A = $01 (down) / $FF (up): move 1 pixel
.f_enemy_step_y
    CLC
    ADC enemy_y
    STA enemy_y
    LDA enemy_index
    ASL
    TAY
    LDA enemy_y
    STA $D005, y
    LDX tmp_X
    STA enemies+2, x
    RTS

; A new sprite (use enemy_index to determinate di sprite index)
; enemy_array_index start of enemy array row
.f_update_enemy_sprite
    ; update sprite
    STA tmp_A
    CLC
    ADC #$80
    LDX enemy_index
    STA $07FA, x
    ; update sprite in enemy array
    LDA tmp_A
    LDX enemy_array_index
    STA enemies, x
    LDX tmp_X
    RTS

.f_get_enemy_sprite_row_column
    CLC
    ADC #$02
    JSR .f_get_sprite_row_column
    RTS

.f_exposion_animation
    LDY enemy_sprite
    INY
    TYA ; new explosion frame
    CMP #sprite_enemy_killed
    BNE +
    STA tmp_A
    LDY enemy_index
    LDA $D015
    AND enemies_sprite_clear_mask, y
    STA $D015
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
KIND_REAVER    = 1
KIND_CRUSHER   = 2
KIND_HUNTER    = 3
KIND_GENERATOR = 4
KIND_SUMMONER  = 5
NUM_ENEMY_KINDS = 6

;                     DRONE            REAVER           CRUSHER           HUNTER           GENERATOR   SUMMONER
kind_sprite_inactive
    !byte             drone_inactive,  reaver_inactive, crusher_inactive, hunter_inactive, generator,  summoner
kind_sprite_left
    !byte             drone_left,      reaver_left,     crusher_left,     hunter_left,     generator,  summoner
kind_sprite_right
    !byte             drone_right,     reaver_right,    crusher_right,    hunter_right,    generator,  summoner
kind_hits
    !byte             $04,             $08,             $10,              $20,             $40,        $20
; frames to wait between two steps (0 = move every frame)
kind_speed
    !byte             $02,             $00,             $01,              $01,             $00,        $00
kind_behaviour
    !byte             BEH_CHASE,       BEH_CHASE,       BEH_PATROL_H,     BEH_HUNT,        BEH_STATIC, BEH_STATIC
; hitbox used against walls, in pixels inside the 24x21 sprite (first / last pixel)
kind_box_x0
    !byte             $04,             $03,             $04,              $02,             $00,        $00
kind_box_x1
    !byte             $13,             $14,             $13,              $15,             $17,        $17
kind_box_y0
    !byte             $03,             $03,             $03,              $00,             $00,        $00
kind_box_y1
    !byte             $12,             $12,             $12,              $14,             $14,        $14

; behaviours
BEH_STATIC   = 0
BEH_CHASE    = 1
BEH_HUNT     = 2
BEH_PATROL_H = 3
BEH_PATROL_V = 4

; address - 1 of each behaviour routine (indexed by BEH_xxx, STATIC unused)
behaviour_lo
    !byte <(update_enemy_end-1), <(.b_chase-1), <(.b_hunt-1), <(.b_patrol_h-1), <(.b_patrol_v-1)
behaviour_hi
    !byte >(update_enemy_end-1), >(.b_chase-1), >(.b_hunt-1), >(.b_patrol_h-1), >(.b_patrol_v-1)

; directions:   NONE  LEFT  RIGHT UP    DOWN
dir_dx      !byte $00,  $FF,  $01,  $00,  $00
dir_dy      !byte $00,  $00,  $00,  $FF,  $01
dir_opposite !byte DIR_NONE, DIR_RIGHT, DIR_LEFT, DIR_DOWN, DIR_UP
