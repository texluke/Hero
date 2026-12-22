; Move active bullets in bullets array
.f_move_bullets
    LDX #$00
-
    ; bullet loop
    STX tmp_X
    LDA bullets, x
    CMP #active_bullet
    BEQ +
    CMP #exploded_bullet
    BEQ ++
    CMP #$FF ; end of array
    BNE ++++
    RTS
+   ; move bullet
    JSR .f_move_bullet
    JMP ++++
++  ; handle explosion
    INX
    LDA bullets, x ; row
    STA tmp_A      ; save X in A (use later to put char)
    INX
    LDY bullets, x ; columns
    INX
    LDA bullets, x ; char
    CMP #explosion_frame_3 ; last frame
    BEQ +++
    INC bullets, x
    LDA bullets, x
    LDX tmp_A       ; restore row
    JSR .f_put_char
    JMP ++++
+++
    LDX tmp_A      ; restore row
    LDA #empty
    JSR .f_put_char
    JSR .f_clear_bullet
++++
    ; go to next bullet
    LDX tmp_X
    LDA #$05
    JSR .f_inc_X
    JMP -
    RTS

; X contains the sprite index
.f_get_enemy
    LDA #$00

    RTS

; on return, in A: $01 collision need to be checked, $00 otherwise
.f_move_bullet
    INX ; X
    LDA bullets, x
    STA bullet_x
    INX ; Y
    LDA bullets, x
    STA bullet_y
    INX ; char
    LDA bullets, x
    STA bullet_char
    INX ; direction
    LDA bullets, x
    STA bullet_direction
    ; remove old bullet
    LDA #empty
    LDX bullet_x
    LDY bullet_y
    JSR .f_put_char
    LDA bullet_direction
    CMP #$01
    BEQ +
    ; bullet left
    DEY
    JMP ++
+
    ; bullet right
    INY
++
    CPY #$28                ; out of the screen (column 40, or $FF on the left)
    BCS +
    JSR .f_get_char
    JSR .f_char_attr
    AND #ATTR_SOLID_SHOT
    BNE +
    LDA bullet_char
    JSR .f_put_char
    ; store new Y
    STY bullet_y
    ; update bullet position in list
    TYA
    LDX tmp_X
    INX
    INX
    STA bullets, x
    LDA #$01
    RTS
+
    JSR .f_clear_bullet
    RTS

; All bullets off (new room: they would erase its walls)
.f_clear_all_bullets
    LDX #$00
-
    LDA bullets, x
    CMP #$FF
    BEQ +
    LDA #free_bullet
    STA bullets, x
    TXA
    CLC
    ADC #$05
    TAX
    BNE -                   ; always
+
    RTS

.f_clear_bullet
    LDX tmp_X ; start of the bullet data row
    LDA #$00
    STA bullets, x
    INX
    STA bullets, x
    INX
    STA bullets, x
    INX
    STA bullets, x
    INX
    STA bullets, x
    RTS

.f_check_hero_bullets_collision
    LDX #$00
--
    STX tmp_X
    LDA bullets, x
    CMP #$01
    BEQ +
    CMP #$FF ; end of array
    BEQ hero_bullets_end
    JMP +++
hero_bullets_end
    RTS
+
    ; init bullet data
    INX ; X
    LDA bullets, x
    STA bullet_x
    INX ; Y
    LDA bullets, x
    STA bullet_y
    INX ; char
    LDA bullets, x
    STA bullet_char
    INX ; direction (need to bouce back the enemy)
    LDA bullets, x
    STA bullet_direction

    ; lowest enemy Y that can still touch the bullet row: row * 8 + 50 + 8
    LDA bullet_x
    ASL
    ASL
    ASL
    CLC
    ADC #58
    STA bullet_max_y
    LDA #$00
    STA bullet_spent

    LDA tet_on
    BEQ +
    JSR .f_tetron_shot      ; alone in his room
    LDX tmp_X
    LDA #$05
    JSR .f_inc_X
    JMP --
+
    ; loop enemies
    LDY #$00
    STY enemy_index
-   ; check enemy
    STY tmp_Y
    LDA enemies, y
    CMP #$FF
    BEQ +++
    CMP #$00
    BEQ +++
    CMP #sprite_exposion_frame_1
    BCS ++                  ; exploding / dead

    STA enemy_sprite
    ; quick reject: the bullet row is above or below the enemy (7 rows for the
    ; biggest one), so the full check runs only for a few enemies
    LDA bullet_max_y
    SEC
    SBC enemies+2, y
    CMP #72
    BCS ++
    INY
    LDA enemies, y
    STA enemy_x
    INY
    LDA enemies, y
    STA enemy_y
    INY
    LDA enemies, y
    STA enemy_msb
    INY
    LDA enemies, y
    STA enemy_hits
    JSR .f_check_enemy_bullet_collision
    LDA bullet_spent
    BNE +++                 ; a bullet hits one enemy only

++
    LDY tmp_Y ; <-- start of enememies matrix line
    LDA #$05
    JSR .f_inc_Y
    INC enemy_index
    JMP -

+++ ; next bullet
    LDX tmp_X
    LDA #$05
    JSR .f_inc_X
    JMP --
    RTS

.f_check_enemy_bullet_collision

    ; handle special enemy collision (bounding box)
    LDA enemy_sprite
    CMP #generator
    BNE +
    ; the generator pulses (sprite moved when small): use its base position
    JSR .f_enemy_base_row_column
    JSR .f_check_generator_bullet_collision
    CMP #$01
    BEQ ++
    RTS
+
    LDX enemy_index
    LDA enemy_kind, x
    CMP #KIND_ANNIHILATOR
    BNE +
    JSR .f_get_enemy_sprite_row_column
    JSR .f_check_big_enemy_bullet_collision
    CMP #$01
    BEQ ++
    RTS
+
    JSR .f_get_enemy_sprite_row_column
    LDA enemy_sprite
    CMP #summoner
    BNE +
    JSR .f_check_summoner_bullet_collision
    CMP #$01
    BEQ ++
    RTS
+

    JSR .f_check_generic_enemy_bullet_collision
    CMP #$01
    BEQ ++
    RTS

++
    ; Hit
    INC bullet_spent
    LDA enemy_index
    CMP boss_slot
    BNE +
    LDA #BOSS_FLASH
    STA boss_flash
+
    LDA enemy_hits
    LDX hero_powerup
    CPX #$01
    BEQ +
    SEC
    SBC #$01
    JMP ++
+
    SEC
    SBC #02
++
    STA enemy_hits
    CMP #$00
    BNE +

    ; enemy destroyed, show explosion
    LDX bullet_x
    LDY bullet_y
    LDA #empty
    JSR .f_put_char
    JSR .f_clear_bullet
    LDY tmp_Y
    STY enemy_array_index
    LDA #sprite_exposion_frame_1
    JSR .f_update_enemy_sprite
    JSR .f_post_enemy_destroyed
    JMP ++ ; update remaining hits to zero
+
    ; enemy hit, show impact explosion
    LDX bullet_x
    LDY bullet_y
    LDA #explosion_frame_1
    JSR .f_put_char
    LDA #exploded_bullet
    LDX tmp_X
    STA bullets, x
    INX
    INX
    INX
    LDA #explosion_frame_1
    STA bullets, x

    ; save new hits point
++
    LDY tmp_Y
    INY
    INY
    INY
    INY
    LDA enemy_hits
    STA enemies, y
    RTS


.f_post_enemy_destroyed
    LDX enemy_index
    CPX boss_slot
    BNE ++
    LDA #$01                ; the boss: all the doors of the level are open
    STA doors_open
    STA vs_on, x
    LDA #$00
    STA boss_flash
    LDA #$FF
    STA boss_slot
    LDA #door
    JSR .f_erase_objects
    JMP .f_doors_text
++
    LDA enemy_sprite
    CMP #generator
    BNE +
    LDA #$01
    STA generator_destroyed
    LDA #barrier
    JSR .f_erase_objects
    ; remove the sparks left around it
    JMP .f_gen_sparks_off
+
    RTS

.f_check_generic_enemy_bullet_collision

    LDA #$00 ; no hit
    ; row
    INX
    CPX bullet_x
    BEQ +
    INX
    CPX bullet_x
    BEQ +
    INX
    CPX bullet_x
    BEQ +
    RTS
+
    ; right
    CPY bullet_y
    BEQ ++
    INY
    CPY bullet_y
    BEQ ++
    INY
    CPY bullet_y
    BEQ ++
    INY
    CPY bullet_y
    BEQ ++
    RTS
++
    LDA #$01 ; hit
    RTS

bullet_max_y
    !byte $00
bullet_spent                ; $01 = the bullet has hit an enemy
    !byte $00

initial_x
    !byte $00
initial_y
    !byte $00

enemy_initial_x
    !byte $00
enemy_initial_y
    !byte $01

; Annihilator: 32 x 32 pixels in the middle of an expanded sprite = 5 rows from X,
; 5 columns from Y + 1
.f_check_big_enemy_bullet_collision
    STX big_row
    STY big_column
    LDA bullet_x
    SEC
    SBC big_row
    CMP #$05
    BCS +
    LDA bullet_y
    CLC                     ; - 1
    SBC big_column
    CMP #$05
    BCS +
    LDA #$01 ; hit
    RTS
+
    LDA #$00
    RTS
big_row
    !byte $00
big_column
    !byte $00

.f_check_generator_bullet_collision

    LDA #$00 ; no hit

    ; left side (top)
    INY    
    INY
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
+
    DEY
    INX
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
+
    DEY
    INX
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
+    
    INX
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
+
    INX
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
+
    
    INY
    INY
    INX
    CPX bullet_x
    BNE +
    CPY bullet_y
    BNE + ; jump to right side
++  
    ; collision detected
    LDA #$01
    RTS

+
    ; right side
    INY
    INY
    INY
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
+
    DEX 
    INY       
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++    
+
    DEX     
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++    
+
    DEX     
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++    
+
    DEX         
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++    
+
    DEX
    DEY         
    CPX bullet_x
    BNE +
    CPY bullet_y
    BEQ ++
    RTS
++  
    LDA #$01
    RTS

.f_check_summoner_bullet_collision
    INX                     ; 32 x 24 pixels in the lower part of the sprite
    INX
    JMP .f_check_big_enemy_bullet_collision

