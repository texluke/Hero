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
    STA $D015               ; no sprites on the title

    LDX #$00
-
    LDA title_screen, x
    STA $0400, x
    LDA title_screen + $100, x
    STA $0500, x
    LDA title_screen + $200, x
    STA $0600, x
    CPX #$E8                ; last page: 1000 - 768 = 232 bytes
    BCS +
    LDA title_screen + $300, x
    STA $0700, x
+
    INX
    BNE -
    RTS

; Called by the game IRQ every frame while on the title screen
; Fire (joystick port 2, bit 4 of $DC00, 0 = pressed) starts the game,
; but only after it has been released once.
.f_title_step
    LDA $DC00
    AND #%00010000
    BEQ +
    ; fire not pressed
    LDA #$01
    STA title_fire_released
    RTS
+
    LDA title_fire_released
    BNE .f_start_game
    RTS

; Leave the title screen and start playing from the current room
.f_start_game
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

; "LEVEL n" written in the start room when the game starts, removed after
; LEVEL_TEXT_FRAMES or when the hero leaves the room. Letters go only on
; empty cells (they are not solid), at LEVEL_TEXT_ROW / LEVEL_TEXT_COL.
LEVEL_TEXT_ROW = 8
LEVEL_TEXT_COL = 16
LEVEL_TEXT_FRAMES = 150     ; 3 seconds
LEVEL_TEXT_POS = SCRN + LEVEL_TEXT_ROW * 40 + LEVEL_TEXT_COL

; Called after every room draw
.f_level_text_show
    LDA level_text_pending
    BNE +
    STA level_text_t        ; another room: the text is gone
    RTS
+
    LDA #$00
    STA level_text_pending
    LDA #LEVEL_TEXT_FRAMES
    STA level_text_t
    JSR .f_level_text_chars
    LDX #$06
-
    LDA LEVEL_TEXT_POS, x
    CMP #empty
    BNE +
    LDA level_text, x
    STA LEVEL_TEXT_POS, x
+
    DEX
    BPL -
    RTS

; Called every frame: remove the text when its time is over
.f_level_text_step
    LDA level_text_t
    BEQ +++
    DEC level_text_t
    BNE +++
    LDX #$06
-
    LDA LEVEL_TEXT_POS, x
    CMP level_text, x
    BNE +
    LDA #empty
    STA LEVEL_TEXT_POS, x
+
    DEX
    BPL -
+++
    RTS

; level_text = "LEVEL n"
.f_level_text_chars
    LDX #$05
-
    LDA map_title, x
    STA level_text, x
    DEX
    BPL -
    LDA current_level
    CLC
    ADC #$30
    STA level_text+6
    RTS

level_text
    !fill 7, $00
level_text_pending
    !byte $00
level_text_t
    !byte $00

game_state
    !byte STATE_TITLE

title_fire_released
    !byte $00

title_screen
    !bin "../resources/hero_title.bin"
