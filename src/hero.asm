.f_move_hero
    ; disable bubble
    SEI                     ; $D010/$D015 are shared with the interrupts
    LDA $D015
    AND #%11111101
    STA $D015
    CLI

    ; set hero to "not moved"
    LDA #$00
    STA hero_moved

    ; save old coordinates
    LDA hero_x
    STA hero_new_x
    LDA hero_x_msb
    STA hero_new_x_msb
    LDA hero_y
    STA hero_new_y

    ; get joystic button
    JSR .f_get_joystick
    CPX #$01
    BEQ +
    CPX #$FF
    BEQ ++
    JMP hero_move_up_down

+
    ; MOVE RIGHT
    LDA hero_moved
    ORA #$01
    STA hero_moved
    LDA #$01 ; facing right
    JSR .f_update_facing
    LDA hero_x
    CLC
    ADC #$2
    BNE +++
    TAX
    LDA hero_x_msb
    ORA #%00000001
    STA hero_new_x_msb
    TXA
    JMP +++
++
    ; MOVE LEFT
    LDA hero_moved
    ORA #$02
    STA hero_moved
    LDA #$00 ; facing right
    JSR .f_update_facing
    LDA hero_x
    SEC
    SBC #$2
    BPL +++
    TAX
    LDA hero_x_msb
    AND #%11111110
    STA hero_new_x_msb
    TXA
+++
    STA hero_new_x

hero_move_up_down
    CPY #$01
    BEQ +
    CPY #$FF
    BEQ ++
    JMP end_hero_move
+
    ; MOVE DOWN
    LDA hero_moved
    ORA #$04
    STA hero_moved
    LDA hero_y
    CLC
    ADC #$2
    JMP +++
++
    ; MOVE UP
    LDA hero_moved
    ORA #$08
    STA hero_moved
    LDA hero_y
    SEC
    SBC #$2
+++
    STA hero_new_y

end_hero_move
    LDA hero_moved
    CMP #$00
    BNE move_hero_contine
    STA hero_bumped     ; ($00) not pushing any more
    RTS ; no move, return

move_hero_contine
    ; check collision
    JSR .f_check_backgroud_collision
    CMP #$01
    BNE +
    ; COOLLIDE!!!!
    SEI
    LDA $D015        ; show bubble on collision
    ORA #%00000011
    STA $D015
    CLI
    JMP .f_hero_bump ; no move, lose energy

    ; room switching
+
    LDA #$00
    STA hero_bumped     ; free to move: the next contact is a new bump
    ; LEFT
    LDA hero_new_x
    CMP #$0E
    BNE ++
    LDA hero_new_x_msb
    AND #$01
    CMP #$00
    BEQ room_left
++
    ; RIGHT
    LDA hero_new_x
    CMP #$44
    BNE +++
    LDA hero_new_x_msb
    AND #$01
    CMP #$01
    BEQ room_right
+++
    ; UP
    LDA hero_new_y
    CMP #$32
    BNE ++++    
    LDA hero_moved
    AND #$08
    CMP #$00
    BNE room_up
++++
    ; DOWN    
    LDA hero_new_y
    CMP #$E6
    BNE +++++
    LDA hero_moved
    AND #$04
    CMP #$00
    BEQ +++++
    JMP room_down
+++++
    JMP +

; ROOM SWITCHING
room_left
    LDA current_room        ; first column of rooms: out of the level
    SEC
    SBC #$01
    JSR .f_is_right_side
    BEQ room_exit
    LDA #$42
    STA hero_new_x
    LDA hero_new_x_msb
    ORA #$01
    STA hero_new_x_msb
    ; switch room left
    DEC current_room
    INC refresh_room
    JMP +
room_exit
    JMP .f_next_level
room_right
    LDA current_room
    JSR .f_is_right_side
    BEQ room_exit
    LDA #$12
    STA hero_new_x
    LDA hero_new_x_msb
    AND #$FE
    STA hero_new_x_msb
    ; switch room left
    INC current_room
    INC refresh_room
    JMP +
room_up
    LDA level_w             ; first row of rooms: out of the level
    CMP current_room
    BCS room_exit
    LDA #$E4
    STA hero_new_y
    LDA current_room        ; one row of rooms up
    SEC
    SBC level_w
    STA current_room
    INC refresh_room
    JMP +
room_down
    LDA current_room
    CLC
    ADC level_w
    CMP level_last
    BEQ +++
    BCS room_exit
+++
    LDA #$34
    STA hero_new_y
    LDA current_room        ; one row of rooms down
    CLC
    ADC level_w
    STA current_room
    INC refresh_room

+
    ; if no collision, finalize move
    ; JSR .f_get_shooting_char
    ; LDA #$00
    ; JSR .f_put_char

    LDA hero_new_x
    STA hero_x
    STA $D000
    STA $D002
    LDA hero_new_y
    STA hero_y
    STA $D001
    STA $D003

    ; handle smb also for the buggle
    SEI
    LDA hero_new_x_msb
    AND #%00000001
    CMP #$01
    BEQ +
    LDA $D010
    AND #%11111100 ; force 1 msb for sprite 2 (bubble)
    JMP ++
+
    ; MSB
    LDA $D010
    ORA #%00000011 ; force 1 msb for sprite 2 (bubble)
++
    ; SAVE MSB
    STA $D010    
    CLI
    LDA hero_new_x_msb
    STA hero_x_msb
    ; shooting point
    ; JSR .f_get_shooting_char
    ; JSR .f_put_char
    ; smoke
hero_no_move
    RTS

; A = room (0..) -> Z set = multiple of the width: last room of its row (or 0)
.f_is_right_side
    CMP #$00
    BEQ +
    SEC
-
    SBC level_w
    BEQ +
    BCS -
+
    RTS

; The hero went out through an opening in the outer wall: next level, with full
; energy and lives (as in the original)
.f_next_level
    LDX current_level
    CPX #LEVEL_LAST
    BCC +
    BNE ++
    JMP .f_show_ending
++
    JMP .f_show_cheats      ; bonus level completed
+
    INX
    STX current_level
; also from the debug keys
.f_start_level
    JSR .f_hero_new_game
    LDA #$01
    STA level_text_pending
    RTS

.f_hero_shooting
    LDA $DC00
    AND #$10
    CMP #$00
    BEQ fire_pressed
    ; fire not pressed
    ; set button released
    LDA #$00
    STA button_pressed
    RTS
fire_pressed
    LDA cheat_fire
    BNE +
    LDA button_pressed
    BEQ +
    RTS
+
    ; set button pressed
    LDA #$01
    STA button_pressed
    ; get a free bullet
    LDX #$00
get_free_bullets
    LDA bullets, x
    CMP #free_bullet
    BEQ shoot    
    CMP #$FF ; end of array
    BEQ no_shoot
    TXA ; 2
    CLC ; 2
    ADC #$05 ; 2
    TAX ; 2
    JMP get_free_bullets
shoot
    STX tmp_X ; store bullets array index
    JSR .f_get_shooting_char
    STA tmp_A ; store shooting char    
    CPY #$28                ; gun outside the screen (either side): no shot
    BCS no_shoot
    JSR .f_get_char
    JSR .f_char_attr        ; walls, and objects: the shot would erase them
    AND #ATTR_SOLID_SHOT
    BNE no_shoot
    ; choose the right char according to sprite coordinates (how?) and gun type
    ; LDA #$2F
    LDA tmp_A
    JSR .f_put_char
    STX tmp ; store bullet X

    ; store bullet position
    LDX tmp_X
    ; ACTIVE
    LDA #$01
    STA bullets, x
    ; X
    INX
    LDA tmp
    STA bullets, x
    ; Y
    INX
    TYA
    STA bullets, x
    ; CHAR
    INX
    LDA tmp_A
    STA bullets, x
    ; DIRECTION
    INX
    LDA hero_facing
    STA bullets, x

no_shoot
    RTS

.f_get_hero_sprite_row_column
    STA tmp_A
    LDA #$00
    JSR .f_get_sprite_row_column
    LDA tmp_A
    RTS

.f_update_facing
    ; in A the facing to be stored
    CMP #$01
    BEQ turn_right
    LDA #$00
    STA hero_facing_switched
    ; turn left
    LDA hero_facing
    CMP #$00
    BEQ f_update_facing_end
    ; hero right
    LDA #$80
    STA $07f8
    DEC hero_facing
    LDA #$01
    STA hero_facing_switched
    ; update hero sprite
    JMP f_update_facing_end
turn_right
    LDA #$00
    STA hero_facing_switched
    LDA hero_facing
    CMP #$01
    BEQ f_update_facing_end
    ; hero left
    LDA #$81
    STA $07f8
    INC hero_facing
    LDA #$01
    STA hero_facing_switched
f_update_facing_end
    RTS

; *****************************************************************************
; ** The hero touches an enemy: one bar less, then he is safe for a while and
; ** blinks. Boxes in software: the VIC collisions do not know who hit whom
; ** (multiplexer, HUD).
; *****************************************************************************
; His solid part inside the sprite, for everything: walls, objects, enemies, shots.
; 8x16 pixels as in the original: the gun and the jetpack do not count. Y0 is odd and
; he moves by 2 pixels: he does not fit in openings of only 2 rows (one of them would
; go around a door of level 4)
HERO_BOX_X0 = 8
HERO_BOX_X1 = 15
HERO_BOX_Y0 = 3
HERO_BOX_Y1 = 18
HERO_SAFE   = 50                ; frames (1 second)

.f_check_hero_enemy_collision
    LDA hero_dying
    BEQ +
    RTS
+
    LDA hero_safe
    BEQ check_enemies
    DEC hero_safe
    LSR                         ; blink: 2 frames on, 2 off, on at the end
    LSR
    SEI
    LDA $D015
    ORA #%00000001
    BCC +
    AND #%11111110
+
    STA $D015
    CLI
    RTS
check_enemies
    LDA eshot_hit               ; hit by a shot (src/eshot.asm)
    BEQ +
    LDA #$00
    STA eshot_hit
    JMP .f_hero_hurt
+
    LDA tet_on
    BEQ +
    LDA tet_x
    STA enemy_x
    LDA tet_x_hi
    STA enemy_msb
    LDA tet_y
    STA enemy_y
    LDY #KIND_TETRON_BOX
    JSR .f_hero_touches
    BCC ++
    JMP .f_hero_hurt
++
    RTS
+
    LDX #MAX_ENEMIES - 1
check_enemy
    LDA vs_on, x
    BEQ check_enemy_next
    LDY enemy_kind, x
    LDA kind_behaviour, y
    CMP #BEH_HOMING
    BNE +
    LDA enemy_timer, x
    CMP #T_MOVE
    BCC check_enemy_next        ; still appearing: harmless
+
    LDY slot_row, x
    LDA enemies, y
    BEQ check_enemy_next
    CMP #sprite_exposion_frame_1
    BCS check_enemy_next        ; exploding / dead
    LDA enemies+1, y
    STA enemy_x
    LDA enemies+2, y
    STA enemy_y
    LDA enemies+3, y
    STA enemy_msb
    LDY enemy_kind, x
    JSR .f_hero_touches
    BCS .f_hero_hurt
check_enemy_next
    DEX
    BPL check_enemy
    RTS

; Y = kind, at enemy_x / enemy_msb / enemy_y -> carry set = it touches the hero.
; Keeps X and Y
.f_hero_touches
    LDA hero_x
    SEC
    SBC enemy_x
    STA touch_lo
    LDA hero_x_msb
    AND #$01
    SBC enemy_msb
    STA touch_hi
    LDA touch_lo
    CLC
    ADC kind_touch_dx, y
    STA touch_lo
    LDA touch_hi
    ADC #$00
    BNE touch_no
    LDA touch_lo
    CMP kind_touch_w, y
    BCS touch_no
    LDA #$00
    STA touch_hi
    LDA hero_y
    SEC
    SBC enemy_y
    BCS +
    DEC touch_hi
+
    CLC
    ADC kind_touch_dy, y
    STA touch_lo
    LDA touch_hi
    ADC #$00
    BNE touch_no
    LDA touch_lo
    CMP kind_touch_h, y
    BCS touch_no
    SEC
    RTS
touch_no
    CLC
    RTS

; One bar less, unless he is safe
.f_hero_hurt
    LDA hero_safe
    ORA cheat_safe
    BNE +
    LDA #HERO_SAFE
    STA hero_safe
    DEC hero_energy
    BNE ++
    JMP .f_hero_dies
++
    JMP .f_hud_update
+
    RTS

; solid part of every kind (x0, x1, y0, y1 inside the sprite), a little smaller
; than the drawing -> the distances at which the hero touches it
KIND_TETRON_BOX = NUM_ENEMY_KINDS
;            drone, reaver, crusher, hunter, generator, summoner, annihilator, Tetron
TOUCH_X0 = [ 5,  4,  5,  4,  6, 12, 10,  8]
TOUCH_X1 = [18, 19, 18, 19, 41, 38, 37, 39]
TOUCH_Y0 = [ 4,  4,  4,  2,  4, 17,  6,  6]
TOUCH_Y1 = [17, 17, 17, 18, 37, 40, 33, 60]
kind_touch_dx                   ; HERO_BOX_X1 - x0
    !for .i, 0, NUM_ENEMY_KINDS { !byte HERO_BOX_X1 - TOUCH_X0[.i] }
kind_touch_w                    ; x1 - x0 + width of the hero
    !for .i, 0, NUM_ENEMY_KINDS { !byte TOUCH_X1[.i] - TOUCH_X0[.i] + HERO_BOX_X1 - HERO_BOX_X0 + 1 }
kind_touch_dy
    !for .i, 0, NUM_ENEMY_KINDS { !byte HERO_BOX_Y1 - TOUCH_Y0[.i] }
kind_touch_h
    !for .i, 0, NUM_ENEMY_KINDS { !byte TOUCH_Y1[.i] - TOUCH_Y0[.i] + HERO_BOX_Y1 - HERO_BOX_Y0 + 1 }
hero_safe                       ; frames left without damage
    !byte $00
touch_lo
    !byte $00
touch_hi
    !byte $00
