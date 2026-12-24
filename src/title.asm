; *****************************************************************************
; ** TITLE SCREEN
; ** Screen data drawn with CharPad using hero_charset.bin
; ** (40x25 screen codes: $20 space, $40 block, $01-$1A letters, $30-$39 digits)
; *****************************************************************************

; Draw the title screen and enter STATE_TITLE
.f_show_title
    LDA #STATE_TITLE
    STA game_state
    LDA #$00
    STA title_fire_released ; wait for a release before accepting fire
    STA info_page
    STA $D015               ; no sprites on the title
    JSR .f_cheats_off
    LDA current_level       ; the bonus level is started only with its key
    CMP #LEVEL_X
    BNE +
    LDA #$01
    STA current_level
+

    LDA #<title_screen      ; packed: pairs of length and char, $00 = end
    STA $FB
    LDA #>title_screen
    STA $FC
    LDA #<SCRN
    STA $FD
    LDA #>SCRN
    STA $FE
title_run
    LDY #$00
    LDA ($FB), y
    BEQ title_done
    STA text_n
    TAX
    INY
    LDA ($FB), y
    DEY
-
    STA ($FD), y
    INY
    DEX
    BNE -
    LDA $FD
    CLC
    ADC text_n
    STA $FD
    BCC +
    INC $FE
+
    LDA $FB
    CLC
    ADC #$02
    STA $FB
    BCC title_run
    INC $FC
    BNE title_run           ; always
title_done
    LDA #<info_text_title
    LDX #>info_text_title
    JSR .f_info_text
    LDA #<info_text_keys    ; "press i for instructions"
    LDX #>info_text_keys
    LDY bonus_open
    BEQ +
    LDA #<info_text_keys_x  ; also "x bonus level"
    LDX #>info_text_keys_x
+
    JMP .f_info_text

; Called by the game IRQ every frame while on the title screen (and on the pages
; of the instructions, src/info.asm)
; Fire (joystick port 2, bit 4 of $DC00, 0 = pressed) starts the game,
; but only after it has been released once.
.f_title_step
    LDA $DC00
    AND #%00010000
    BEQ +
    ; fire not pressed
    LDA #$01
    STA title_fire_released
    JMP .f_info_step
+
    LDA title_fire_released
    BEQ +
    LDA info_page
    CMP #INFO_ENDING
    BCC .f_start_game
    BNE ++
    JMP .f_show_bonus       ; after the final text
++
    JMP .f_show_title
+
    RTS

; Leave the title screen and start playing from the current room
.f_start_game
    JSR .f_info_sprites_off
    LDA #STATE_PLAYING
    STA game_state
    JSR .f_hero_new_game    ; room and enemies are drawn on the next frame
    LDA #$01
    STA level_text_pending  ; show "LEVEL n" in it
    SEI
    LDA $D015
    ORA #%00000001          ; enable hero sprite
    STA $D015
    CLI
    RTS

; Messages over the room, removed after LEVEL_TEXT_FRAMES or when the hero leaves
; the room: "LEVEL n" in the start room, "DOOR OPENED" when the boss dies. Letters
; go only on empty cells (they are not solid), at LEVEL_TEXT_ROW / LEVEL_TEXT_COL.
LEVEL_TEXT_LEN = 12
LEVEL_TEXT_ROW = 8
LEVEL_TEXT_COL = 14
LEVEL_TEXT_FRAMES = 150     ; 3 seconds

; Called after every room draw
.f_level_text_show
    LDA level_text_pending
    BNE +
    STA level_text_t        ; another room: the text is gone
    RTS
+
    LDA #$00
    STA level_text_pending
    LDX current_level
    LDA level_name-1, x
    STA text_level + 8
    LDY #text_level - texts
; Show the message at texts + Y, on the first row with room for all of it: from
; LEVEL_TEXT_ROW down, then from the top. No such row: LEVEL_TEXT_ROW, cut by the walls
.f_text_show
    TYA
    PHA
    JSR .f_flames_remove        ; or they would leave holes in the text
    PLA
    TAY
    LDX #$00
-
    LDA texts, y
    CMP #$20
    BNE +
    LDA #empty
+
    STA level_text, x
    INY
    INX
    CPX #LEVEL_TEXT_LEN
    BNE -
    LDX #LEVEL_TEXT_ROW
text_try_row
    LDY #LEVEL_TEXT_LEN - 1
-
    LDA level_text, y
    CMP #empty
    BEQ +                   ; nothing to write here
    STY text_n
    TYA
    CLC
    ADC #LEVEL_TEXT_COL
    TAY
    JSR .f_get_char
    LDY text_n
    CMP #empty
    BNE text_next_row
+
    DEY
    BPL -
    BMI text_write          ; always
text_next_row
    INX
    CPX #24
    BNE +
    LDX #$01
+
    CPX #LEVEL_TEXT_ROW
    BNE text_try_row
text_write
    LDA ScreenRAMRowTableLow, x
    CLC
    ADC #LEVEL_TEXT_COL
    STA text_pos
    LDA ScreenRAMRowTableHigh, x
    ADC #$00
    STA text_pos + 1
    JSR .f_text_ptr
    LDY #LEVEL_TEXT_LEN - 1
-
    LDA ($FD), y
    CMP #empty
    BNE +
    LDA level_text, y
    STA ($FD), y
+
    DEY
    BPL -
    LDA #LEVEL_TEXT_FRAMES
    STA level_text_t
    RTS

.f_text_ptr
    LDA text_pos
    STA $FD
    LDA text_pos + 1
    STA $FE
    RTS
text_pos
    !word $0000
text_n
    !byte $00

; Called every frame: remove the text when its time is over
.f_level_text_step
    LDA level_text_t
    BEQ +++
    DEC level_text_t
    BNE +++
.f_text_clear
    JSR .f_text_ptr
    LDY #LEVEL_TEXT_LEN - 1
-
    LDA ($FD), y
    CMP level_text, y
    BNE +
    LDA #empty
    STA ($FD), y
+
    DEY
    BPL -
+++
    RTS

; The boss is dead: "DOOR OPENED", or "DOORS OPENED" if the level has more than one
.f_doors_text
    JSR .f_text_remove
    LDA level_objects
    STA $FB
    LDA level_objects + 1
    STA $FC
    LDX #$00                ; doors
doors_count
    LDY #$00
    LDA ($FB), y
    CMP #$FF
    BEQ ++
    INY
    LDA ($FB), y
    CMP #door
    BNE +
    INX
+
    LDA $FB
    CLC
    ADC #OBJECT_SIZE
    STA $FB
    BCC doors_count
    INC $FC
    BNE doors_count         ; always
++
    LDY #text_door - texts
    CPX #$02
    BCC +
    LDY #text_doors - texts
+
    JMP .f_text_show

.f_map_text
    JSR .f_text_remove
    LDY #text_map - texts
    JMP .f_text_show

.f_exit_text
    JSR .f_text_remove
    LDY #text_exit - texts
    JMP .f_text_show

.f_checkpoint_text
    JSR .f_text_remove
    LDY #text_checkpoint - texts
    JMP .f_text_show

; Another message is coming: take away the old one, if any
.f_text_remove
    LDA level_text_t
    BEQ +
    JMP .f_text_clear
+
    RTS

; screen codes, LEVEL_TEXT_LEN each
texts
text_level
    !byte empty, empty, 12, 5, 22, 5, 12, empty, $30, empty, empty, empty
text_door
    !byte 4, 15, 15, 18, empty, 15, 16, 5, 14, 5, 4, empty
text_doors
    !byte 4, 15, 15, 18, 19, empty, 15, 16, 5, 14, 5, 4
text_checkpoint
    !byte empty, 3, 8, 5, 3, 11, 16, 15, 9, 14, 20, empty
text_map                    ; "map ready f1"
    !byte 13, 1, 16, empty, 18, 5, 1, 4, 25, empty, 6, $31
; (here a space is written as an empty cell)
text_exit
    !scr "exit opened "
text_safe_on                ; cheat codes
    !scr " invincible "
text_safe_off
    !scr "mortal again"
text_map_off
    !scr "  map off   "
text_lives
    !scr " max lives  "
text_gun_on
    !scr "  supergun  "
text_gun_off
    !scr "no supergun "
text_fire_on
    !scr " rapid fire "
text_fire_off
    !scr "single shot "
text_walls_on
    !scr " walls  off "
text_walls_off
    !scr "  walls on  "
text_pause
    !scr "   pause    "
text_explode
    !scr "  explode   "
!if * - texts > 256 { !error "too many texts for an 8 bit index" }
level_text
    !fill LEVEL_TEXT_LEN, empty
level_text_pending
    !byte $00
level_text_t
    !byte $00

game_state
    !byte STATE_TITLE

title_fire_released
    !byte $00

title_screen
    !bin "../resources/hero_title.rle"      ; from hero_title.bin (tools/levels/pack_all.py)
