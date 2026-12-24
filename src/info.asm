; *****************************************************************************
; ** INSTRUCTIONS: key I on the title screen
; ** title -> how to play -> enemies (picture and hits to destroy) -> title.
; ** Fire starts the game from every page. The state is still STATE_TITLE, info_page
; ** says what is on the screen. Hits and sprites come from the tables of enemy.asm.
; *****************************************************************************
INFO_PAGES = 2
INFO_ENDING = 3             ; info_page: the final text
INFO_BONUS  = 4             ; the bonus level is open (texts in cheats.asm)
INFO_CHEATS = 5             ; bonus level completed: the cheat codes
INFO_SPRITE = 1             ; first hardware sprite: 7 enemies on 1..7, 0 is the hero

; Called every frame on the title, joystick button up
.f_info_step
    INC info_timer
    LDA info_page
    CMP #2
    BNE +
    JSR .f_info_animate
+
    ; I = port A bit 4 low, $DC01 bit 1. Port A is shared with the joystick
    LDA $DC00
    TAX
    AND #%00011111
    CMP #%00011111
    BEQ +
    RTS
+
    ; X on the title: bonus level, once it is open. Port A bit 2 low, $DC01 bit 7
    LDA bonus_open
    BEQ +
    LDA info_page
    BNE +
    LDA #%11111011
    STA $DC00
    LDA $DC01
    STX $DC00
    BMI +
    LDA #LEVEL_X
    STA current_level
    JMP .f_start_game
+
    LDA #%11101111
    STA $DC00
    LDA $DC01
    STX $DC00
    AND #%00000010
    BEQ +
    LDA #$00
    STA info_key_down
info_step_end
    RTS
+
    LDA info_key_down
    BNE info_step_end       ; still held down
    INC info_key_down
; Next page
.f_info_next
    JSR .f_info_sprites_off
    LDX info_page
    INX
    CPX #INFO_PAGES + 1
    BCC +
    JMP .f_show_title
+
    STX info_page
    JSR .f_info_clear
    LDA info_page
    CMP #2
    BNE +
    JMP .f_info_enemies
+
    LDA #<info_text_play
    LDX #>info_text_play
    JSR .f_info_text
    ; the objects, next to their lines
    LDA #heart
    STA SCRN + INFO_HEART_ROW * 40 + 3
    LDA #powerup
    STA SCRN + (INFO_HEART_ROW + 2) * 40 + 3
    LDA #map_item
    STA SCRN + (INFO_HEART_ROW + 4) * 40 + 3
    RTS

; The game is over, the hero has won. Fire: the bonus level is open, then the title
.f_show_ending
    LDA #$01
    STA bonus_open
    LDA #INFO_ENDING
    JSR .f_show_page
    LDA #<info_text_ending
    LDX #>info_text_ending
    JMP .f_info_text
.f_show_bonus
    LDA #INFO_BONUS
    JSR .f_show_page
    LDA #<info_text_bonus
    LDX #>info_text_bonus
    JMP .f_info_text
; Bonus level completed
.f_show_cheats
    LDA #INFO_CHEATS
    JSR .f_show_page
    LDA #<info_text_cheats
    LDX #>info_text_cheats
    JMP .f_info_text

; Empty page A, out of the game: fire has to be pressed again
.f_show_page
    STA info_page
    LDA #STATE_TITLE
    STA game_state
    LDA #$01
    STA current_level       ; the next game starts from the beginning
    LDA #$00
    STA title_fire_released
    STA tet_dying
    JSR .f_info_sprites_off
    JMP .f_info_clear

.f_info_clear
    LDX #250
    LDA #$20
-
    STA SCRN - 1, x
    STA SCRN + 249, x
    STA SCRN + 499, x
    STA SCRN + 749, x
    DEX
    BNE -
    RTS

; Back to normal: the sprite of the bubble was used too
.f_info_sprites_off
    LDA #$00
    STA $D015
    STA $D017
    STA $D01D
    STA $D010
    LDA #$82
    STA $07F9
    RTS

.f_info_enemies
    LDA #<info_text_enemies
    LDX #>info_text_enemies
    JSR .f_info_text
    LDX #NUM_ENEMY_KINDS - 1
-
    STX info_i
    ; sprite
    TXA
    ASL
    TAY
    LDA info_x, x
    STA $D000 + INFO_SPRITE * 2, y
    LDA info_y, x
    STA $D001 + INFO_SPRITE * 2, y
    ; hits to destroy it, under its name
    LDA kind_hits, x
    LDY info_col, x
    PHA
    LDA info_row, x
    TAX
    PLA
    JSR .f_info_number
    LDX info_i
    DEX
    BPL -
    JSR info_pictures
    LDA #INFO_EXPANDED
    STA $D017
    STA $D01D
    LDA #$FF - ((1 << INFO_SPRITE) - 1)
    STA $D015
    RTS

; The enemies alternate their two pictures (appearing / moving)
.f_info_animate
    LDA info_timer
    AND #$1F
    BNE +
info_pictures
    LDX #NUM_ENEMY_KINDS - 1
-
    LDA kind_sprite_inactive, x
    LDY info_timer
    CPY #$80
    BCC ++
    LDA kind_sprite_right, x
++
    ORA #$80
    STA $07F8 + INFO_SPRITE, x
    DEX
    BPL -
+
    RTS

; A = number (0..199) at row X, column Y, 3 cells, no zeros in front
.f_info_number
    PHA
    LDA ScreenRAMRowTableLow, x
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    STA $FE
    PLA
    LDX #$30
    CMP #100
    BCC +
    SBC #100
    INX
+
    CPX #$30
    BEQ +
    PHA
    TXA
    STA ($FD), y
    INY
    PLA
    LDX #$30
    BNE ++                  ; always: tens even if 0
+
    CMP #10
    BCC +++
++
-
    CMP #10
    BCC +
    SBC #10
    INX
    BNE -                   ; always
+
    PHA
    TXA
    STA ($FD), y
    INY
    PLA
+++
    ORA #$30
    STA ($FD), y
    RTS

; A / X = low / high of a list of lines: row, column, screen codes, $00. $FF at the end
.f_info_text
    STA $FB
    STX $FC
info_text_line
    LDY #$00
    LDA ($FB), y
    BMI info_text_end
    TAX
    INY
    LDA ($FB), y
    CLC
    ADC ScreenRAMRowTableLow, x
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    ADC #$00
    STA $FE
    LDA #$02
    JSR info_text_skip
    LDY #$00
-
    LDA ($FB), y
    BEQ +
    STA ($FD), y
    INY
    BNE -                   ; always
+
    INY
    TYA
    JSR info_text_skip
    JMP info_text_line
info_text_skip              ; $FB/$FC += A
    CLC
    ADC $FB
    STA $FB
    BCC info_text_end
    INC $FC
info_text_end
    RTS

INFO_HEART_ROW = 13
info_text_title
    !byte 19, 1                 ; the SID tune included in main.asm
    !scr "music richard bayliss", 0
    !byte $FF
info_text_keys_x
    !byte 24, 3
    !scr "i instructions     x bonus level x", 0
    !byte $FF
info_text_keys
    !byte 24, 8
    !scr "press i for instructions", 0
    !byte $FF
; (never two lines without an empty one between them: this font fills the cell)
info_text_play
    !byte 0, 14
    !scr "how to play", 0
    !byte 3, 3
    !scr "joystick port 2   f1 map   p pause", 0
    !byte 5, 3
    !scr "break the generator for the barriers", 0
    !byte 7, 3
    !scr "kill the boss for the doors", 0
    !byte 9, 3
    !scr "then find the way out", 0
    !byte 11, 3
    !scr "walls enemies and shots hurt", 0
    !byte INFO_HEART_ROW, 6
    !scr "all the energy back", 0
    !byte INFO_HEART_ROW + 2, 6
    !scr "supergun  one shot hits twice", 0
    !byte INFO_HEART_ROW + 4, 6
    !scr "f1 shows the whole level", 0
    !byte 20, 3
    !scr "original game design script code", 0
    !byte 22, 3
    !scr "graphics sfx music  daniel remar", 0
    !byte 24, 5
    !scr "i  the enemies    fire  start", 0
    !byte $FF

; enemies page: 2 columns x 4 rows of 5 lines
info_text_enemies
    !byte 0, 12
    !scr "hits to destroy", 0
    !byte 3, 8
    !scr "drone", 0
    !byte 3, 28
    !scr "reaver", 0
    !byte 8, 8
    !scr "crusher", 0
    !byte 8, 28
    !scr "hunter", 0
    !byte 13, 8
    !scr "summoner", 0
    !byte 13, 28
    !scr "generator", 0
    !byte 18, 8
    !scr "annihilator", 0
    !byte 18, 28
    !scr "tetron", 0
    !byte 20, 28
    !scr "good luck", 0
    !byte 24, 10
    !scr "i  back    fire  start", 0
    !byte $FF

;          DRONE  REAVER  CRUSHER  HUNTER  GENERATOR  SUMMONER  ANNIHILATOR
; row and column of the hits
info_row
    !byte  5,     5,      10,      10,     15,        15,       20
info_col
    !byte  8,     28,     8,       28,     28,        8,        8
; sprites: a box of 48 x 40 pixels at column 1 / 21, the small ones in its middle
INFO_X0 = 24 + 8
INFO_X1 = 24 + 21 * 8
info_x
    !byte  INFO_X0 + 12, INFO_X1 + 12, INFO_X0 + 12, INFO_X1 + 12, INFO_X1, INFO_X0, INFO_X0
info_y
    !byte  50 + 2 * 8 + 10, 50 + 2 * 8 + 10, 50 + 7 * 8 + 10, 50 + 7 * 8 + 10
    !byte  50 + 12 * 8, 50 + 12 * 8 - 8, 50 + 17 * 8
INFO_EXPANDED = %11100000   ; generator, summoner, annihilator (sprites 5..7)

info_page                   ; 0 = title, 1 = how to play, 2 = enemies
    !byte $00
info_key_down
    !byte $00
info_timer
    !byte $00
info_i
    !byte $00
