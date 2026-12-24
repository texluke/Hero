; *****************************************************************************
; ** CHEAT CODES, typed while playing (the same as in the original, by Daniel Remar,
; ** plus RGXTRA for the bonus level): the last 6 letters are compared with the table.
; ** The keyboard shares port A with the joystick: it is read only while that is idle.
; ** The codes that stay on (cheat_xxx) are switched off by the title screen.
; *****************************************************************************
CHEATS = 9

.f_cheat_step
    LDA hero_dying
    ORA tet_dying
    BNE cheat_no
    LDA $DC00               ; read only once: this value goes back to the port, and with
    TAX                     ; a direction in it the joystick would look pressed for ever
    AND #%00011111
    CMP #%00011111
    BEQ +
cheat_no                    ; joystick in use
    RTS
+
    TXA
    PHA
    LDA #$00
    STA cheat_letter
    LDX #$07                ; rows 7..1 (no letters in row 0)
cheat_row
    LDA cheat_row_mask, x
    STA $DC00
    LDA $DC01
    EOR #$FF                ; 1 = pressed
    STA cheat_t
    LDA cheat_prev, x
    EOR #$FF
    AND cheat_t             ; pressed now and not in the last frame
    PHA
    LDA cheat_t
    STA cheat_prev, x
    PLA
    BEQ cheat_row_next
    LDY #$08
-
    DEY
    ASL
    BCC -
    STY cheat_t             ; column
    TXA
    ASL
    ASL
    ASL
    ORA cheat_t
    TAY
    LDA cheat_keys - 8, y
    BEQ cheat_row_next      ; not a letter
    STA cheat_letter
cheat_row_next
    DEX
    BNE cheat_row
    PLA
    STA $DC00
    LDA cheat_letter
    BEQ cheat_end
    LDX game_paused
    BNE cheat_pause         ; only P
    ; one more letter
    LDX #$00
-
    LDA cheat_typed + 1, x
    STA cheat_typed, x
    INX
    CPX #$05
    BNE -
    LDA cheat_letter
    STA cheat_typed + 5
    ; all the codes begin with RG
    LDA cheat_typed
    CMP #$12
    BNE cheat_pause
    LDA cheat_typed + 1
    CMP #$07
    BNE cheat_pause
    LDX #(CHEATS - 1) * 4
cheat_compare
    LDA cheat_codes, x
    CMP cheat_typed + 2
    BNE +
    LDA cheat_codes + 1, x
    CMP cheat_typed + 3
    BNE +
    LDA cheat_codes + 2, x
    CMP cheat_typed + 4
    BNE +
    LDA cheat_codes + 3, x
    CMP cheat_typed + 5
    BEQ cheat_found
+
    DEX
    DEX
    DEX
    DEX
    BPL cheat_compare
; Not a code (RGCLIP ends with P too): P = pause on / off
cheat_pause
    LDA cheat_letter
    CMP #$10
    BNE cheat_end
    LDA game_paused
    EOR #$01
    STA game_paused
    BEQ +
    LDY #text_pause - texts
    JMP .f_cheat_text
+
    JMP .f_text_remove
cheat_end
    RTS
cheat_found
    TXA
    LSR
    LSR
    TAX
    LDA cheat_do_lo, x
    STA cheat_jump + 1
    LDA cheat_do_hi, x
    STA cheat_jump + 2
cheat_jump
    JMP cheat_end           ; (address changed above)

cheat_do_safe
    LDY #text_safe_off - texts
    LDA cheat_safe
    EOR #$01
    STA cheat_safe
    BEQ .f_cheat_text
    LDY #text_safe_on - texts
; Message Y of the texts of title.asm
.f_cheat_text
    TYA
    PHA
    JSR .f_text_remove
    PLA
    TAY
    JMP .f_text_show

cheat_do_map
    LDY #text_map_off - texts
    LDA cheat_map
    EOR #$01
    STA cheat_map
    STA map_full
    BEQ .f_cheat_text
    LDY #text_map - texts
    BNE .f_cheat_text       ; always

cheat_do_lives
    LDA #MAX_LIVES
    STA hero_lives
    JSR .f_hud_update
    LDY #text_lives - texts
    BNE .f_cheat_text       ; always

cheat_do_gun
    LDY #text_gun_off - texts
    LDA hero_powerup
    EOR #$01
    STA hero_powerup
    BEQ .f_cheat_text
    LDY #text_gun_on - texts
    BNE .f_cheat_text       ; always

cheat_do_fire
    LDY #text_fire_off - texts
    LDA cheat_fire
    EOR #$01
    STA cheat_fire
    BEQ .f_cheat_text
    LDY #text_fire_on - texts
    BNE .f_cheat_text       ; always

cheat_do_walls
    LDY #text_walls_off - texts
    LDA cheat_walls
    EOR #$01
    STA cheat_walls
    BEQ .f_cheat_text
    LDY #text_walls_on - texts
    BNE .f_cheat_text       ; always

cheat_do_explode
    LDY #text_explode - texts
    JSR .f_cheat_text
    LDA #$00
    STA hero_energy
    JMP .f_hero_dies

cheat_do_bonus
    LDA #LEVEL_X
    STA current_level
    JMP .f_start_level

cheat_do_skip = .f_next_level

; Title screen: everything back to normal
.f_cheats_off
    LDA #$00
    STA cheat_safe
    STA cheat_map
    STA cheat_fire
    STA cheat_walls
    STA cheat_typed + 5
    RTS

cheat_codes                 ; after RG
    !scr "iosa", "fill", "cats", "give", "cell", "wish", "null", "clip", "xtra"
cheat_do_lo
    !byte <cheat_do_safe, <cheat_do_map, <cheat_do_lives, <cheat_do_gun, <cheat_do_fire
    !byte <cheat_do_skip, <cheat_do_explode, <cheat_do_walls, <cheat_do_bonus
cheat_do_hi
    !byte >cheat_do_safe, >cheat_do_map, >cheat_do_lives, >cheat_do_gun, >cheat_do_fire
    !byte >cheat_do_skip, >cheat_do_explode, >cheat_do_walls, >cheat_do_bonus

cheat_row_mask
    !for i, 0, 7 { !byte $FF - (1 << i) }
; keyboard rows 1..7, columns 0..7: screen codes of the letters, 0 = another key
cheat_keys
    !scr 0, "w", "a", 0, "z", "s", "e", 0
    !scr 0, "r", "d", 0, "c", "f", "t", "x"
    !scr 0, "y", "g", 0, "b", "h", "u", "v"
    !scr 0, "i", "j", 0, "m", "k", "o", "n"
    !scr 0, "p", "l", 0, 0, 0, 0, 0
    !scr 0, 0, 0, 0, 0, 0, 0, 0
    !scr 0, 0, 0, 0, 0, 0, "q", 0

game_paused                 ; $01 = key P: nothing moves, the music goes on
    !byte $00
cheat_safe                  ; $01 = nothing hurts the hero
    !byte $00
cheat_map                   ; $01 = F1 shows the whole level, always
    !byte $00
cheat_fire                  ; $01 = he goes on shooting while fire is down
    !byte $00
cheat_walls                 ; $01 = he goes through the walls
    !byte $00
bonus_open                  ; $01 = the last boss is dead: key X on the title screen
    !byte $00
cheat_letter
    !byte $00
cheat_t
    !byte $00
cheat_prev                  ; keys down in the last frame, per row
    !fill 8, $00
cheat_typed                 ; last 6 letters
    !fill 6, $00

; --- pages shown at the end (format of info.asm) -------------------------------
; After the final text: the bonus level is open (story by Daniel Remar)
info_text_bonus
    !byte 0, 13
    !scr "bonus level x", 0
    !byte 3, 3
    !scr "while exploring the asteroid base", 0
    !byte 5, 3
    !scr "hero finds himself trapped in a", 0
    !byte 7, 3
    !scr "remote sector surrounded on all", 0
    !byte 9, 3
    !scr "sides by heavy opposition a swarm", 0
    !byte 11, 3
    !scr "of machines has barricaded the", 0
    !byte 13, 3
    !scr "only exit this will be a battle", 0
    !byte 15, 3
    !scr "to remember", 0
    !byte 19, 3
    !scr "press x on the title screen", 0
    !byte 21, 3
    !scr "or type rgxtra while playing", 0
    !byte 24, 14
    !scr "fire  title", 0
    !byte $FF
; Bonus level completed: all the codes
info_text_cheats
    !byte 0, 11
    !scr "level x completed", 0
    !byte 3, 2
    !scr "type these cheat codes during play", 0
    !byte 6, 5
    !scr "rgiosa   invincible", 0
    !byte 8, 5
    !scr "rgfill   whole map on f1", 0
    !byte 10, 5
    !scr "rgcats   max lives", 0
    !byte 12, 5
    !scr "rggive   supergun", 0
    !byte 14, 5
    !scr "rgcell   rapid fire", 0
    !byte 16, 5
    !scr "rgwish   next level", 0
    !byte 18, 5
    !scr "rgnull   explode", 0
    !byte 20, 5
    !scr "rgclip   pass through walls", 0
    !byte 22, 5
    !scr "rgxtra   bonus level x", 0
    !byte 24, 14
    !scr "fire  title", 0
    !byte $FF
