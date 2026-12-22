; *****************************************************************************
; ** Debug keys (LEVEL_KEYS = 1 in main.asm), only while playing:
; **   F3 = previous level, F5 = next level, F7 = load this level again.
; ** (F1 = map, map.asm. F2, F4... do not exist on the C64: they are SHIFT + F1...)
; *****************************************************************************
!if LEVEL_KEYS {
KEY_F7 = %00001000          ; keyboard row 0 (port A bit 0 low), columns 3, 5, 6
KEY_F3 = %00100000
KEY_F5 = %01000000

; Port A is shared with the joystick: keys are read only while it is idle
.f_level_keys
    LDA $DC00
    TAX                     ; idle value of port A, restored below
    AND #%00011111
    CMP #%00011111
    BNE level_keys_end      ; joystick in use
    LDA #%11111110
    STA $DC00
    LDA $DC01
    STX $DC00
    EOR #$FF                ; 1 = pressed
    AND #KEY_F3 | KEY_F5 | KEY_F7
    TAY
    BEQ level_keys_up
    LDA level_key_down
    BNE level_keys_end      ; still held down
    INC level_key_down
    LDX current_level
    CPY #KEY_F5
    BNE +
    INX                     ; next, after the last one the first
    CPX #LEVEL_COUNT + 1
    BNE ++
    LDX #$01
+
    CPY #KEY_F3
    BNE ++
    DEX                     ; previous, before the first one the last
    BNE ++
    LDX #LEVEL_COUNT
++
    STX current_level
    JSR .f_hero_new_game    ; full energy and lives, room drawn in this frame
    LDA #$01
    STA level_text_pending
    RTS
level_keys_up
    STA level_key_down      ; ($00)
level_keys_end
    RTS

level_key_down
    !byte $00
}
