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
    LDA #$01
    STA refresh_room        ; draw room and place enemies on the next frame
    LDA $D015
    ORA #%00000001          ; enable hero sprite
    STA $D015
    RTS

game_state
    !byte STATE_TITLE

title_fire_released
    !byte $00

title_screen
    !bin "../resources/hero_title.bin"
