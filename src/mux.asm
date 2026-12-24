; *****************************************************************************
; ** ENEMY SPRITE MULTIPLEXER: MAX_ENEMIES (7) virtual sprites on the 6
; ** hardware sprites 2..7 (0 and 1 are the hero and the bubble)
; **
; ** The enemy code never writes the VIC: it writes the virtual sprites vs_xxx,
; ** indexed by slot. Every frame:
; **   .f_mux_build  end of the game logic: virtual sprites -> display list
; **   .f_mux_show   line $20: display list -> VIC (this also takes the sprites
; **                 back from the HUD of the lower border, src/hud.asm)
; **   .f_mux_irq    below the first sprite completely drawn: the same hardware
; **                 sprite shows the 7th enemy (the lowest one)
; ** When the 7 enemies are too close vertically the VIC cannot show them all:
; ** one is left out in turn, a different one every frame (light flicker).
; *****************************************************************************

MUX_HW     = 6              ; hardware sprites for the enemies
MUX_FIRST  = 2              ; the first one
MUX_MARGIN = 5              ; lines needed to reprogram a sprite
!if MAX_ENEMIES != MUX_HW + 1 { !error "mux: written for 6 + 1 enemies" }

; ---------- line $20: show the display list ----------
.f_mux_show
    LDA $D015               ; hero and bubble back
    ORA hero_hidden
    STA $D015
    LDA #$00
    STA hero_hidden
    STA mux_on
    STA mt_on
    LDA game_state
    CMP #STATE_PLAYING
    BEQ +
    JMP .f_mux_next_irq
+
    !for i, 0, MUX_HW - 1 {
        LDA dl_x + i
        STA $D000 + (MUX_FIRST + i) * 2
        LDA dl_y + i
        STA $D001 + (MUX_FIRST + i) * 2
        LDA dl_ptr + i
        STA $07F8 + MUX_FIRST + i
    }
    LDA $D010
    AND #%00000011
    ORA dl_msb
    STA $D010
    LDA dl_exp
    STA $D017
    STA $D01D
    LDA $D015
    AND #%00000011
    ORA dl_on
    STA $D015
    ; the same for the third row of Tetron
    LDX #$03
-
    LDA dt_on, x
    STA mt_on, x
    DEX
    BPL -
    ; private copy of the 7th enemy: .f_mux_build may run before it is used
    LDX #DL_LAST_SIZE - 1
-
    LDA dl_last, x
    STA mux_last, x
    DEX
    BPL -
    ; fall through

; Next raster interrupt: Tetron, the 7th enemy, or the lower border
.f_mux_next_irq
    LDA mt_on
    BEQ +
    LDA mt_line
    STA $D012
    LDA #<.f_tetron_irq
    LDX #>.f_tetron_irq
    JMP ++
+
    LDA mux_on
    BEQ .f_mux_border_irq
    LDA mux_line
    STA $D012
    LDA #<.f_mux_irq
    LDX #>.f_mux_irq
    JMP +
.f_mux_border_irq
    LDA #$F8
    STA $D012
    LDA #<.f_boder_irq
    LDX #>.f_boder_irq
+
++
    STA $0314
    STX $0315
    RTS

; The VIC compares only 8 bits of the raster line: a sprite with Y < 56 starts again on
; line 256 + Y, and its end would be seen in the open upper border. The enemies are
; switched off by the HUD; hero and bubble here (line $FF), until .f_mux_show. Not while
; the game logic is running: it may be changing $D015
.f_hero_hide
    LDA game_state
    CMP #STATE_PLAYING
    BNE +
    LDA logic_busy
    BNE +
    LDA $D015
    AND #%00000011
    STA hero_hidden
    EOR $D015
    STA $D015
+
    RTS
hero_hidden                 ; bits of $D015 to be switched on again
    !byte $00

; ---------- the 7th enemy on a sprite already drawn. It interrupts the game
; ---------- logic: only its own variables here ----------
.f_mux_irq
    LDY mux_hw
    LDA mux_ptr
    STA $07F8, y
    LDA $D010
    AND sprite_clear_mask, y
    ORA mux_msb
    STA $D010
    LDA $D017
    AND sprite_clear_mask, y
    ORA mux_exp
    STA $D017
    STA $D01D
    TYA
    ASL
    TAY
    LDA mux_x
    STA $D000, y
    LDA mux_y               ; last: it starts the sprite
    STA $D001, y
    JSR .f_mux_border_irq
    ASL $D019
    JMP $EA7E

; ---------- end of the game logic: virtual sprites -> display list ----------
.f_mux_build
    LDA #$00
    STA dl_last_on
    STA dt_on
    LDX tet_on
    BEQ +
    JMP .f_tetron_build
+
    STA dl_on
    STA dl_msb
    STA dl_exp
    LDA #$FF
    STA mb_low              ; no enemy without its own hardware sprite
    ; are there more enemies than sprites?
    LDX #MAX_ENEMIES - 1
-
    LDA vs_on, x
    BEQ mb_direct           ; a free slot: no
    DEX
    BPL -

    ; the lowest enemy waits for the first sprite completely drawn
    LDX #MAX_ENEMIES - 1
    LDA #$00
    STA mb_best
-
    LDA vs_y, x
    CMP mb_best
    BCC +
    STA mb_best
    STX mb_low
+
    DEX
    BPL -
    LDA #$FF
    STA mb_best
    LDX #MAX_ENEMIES - 1
-
    CPX mb_low
    BEQ +
    LDY vs_exp, x
    LDA vs_y, x
    CLC
    ADC mb_height, y
    BCS +
    CMP mb_best
    BCS +
    STA mb_best
    STX mb_top
+
    DEX
    BPL -
    ; are there enough lines between the two?
    LDX mb_low
    LDA mb_best
    CLC
    ADC #MUX_MARGIN
    BCS mb_flicker
    CMP vs_y, x
    BCS mb_flicker
    INC dl_last_on
    BNE mb_direct           ; always

    ; too close: leave out one enemy, the next one every frame
mb_flicker
    LDX mb_rot
    INX
    CPX #MAX_ENEMIES
    BCC +
    LDX #$00
+
    STX mb_rot
    STX mb_low

    ; every enemy but mb_low gets a hardware sprite
mb_direct
    LDY #$00
    LDX #$00
mb_direct_loop
    CPX mb_low
    BEQ mb_direct_next
    LDA vs_on, x
    BEQ mb_direct_next
    TYA
    STA mb_hw, x
    LDA vs_x, x
    STA dl_x, y
    LDA vs_y, x
    STA dl_y, y
    LDA vs_ptr, x
    STA dl_ptr, y
    LDA dl_on
    ORA enemies_sprite_mask, y
    STA dl_on
    LDA vs_msb, x
    BEQ +
    LDA dl_msb
    ORA enemies_sprite_mask, y
    STA dl_msb
+
    LDA vs_exp, x
    BEQ +
    LDA dl_exp
    ORA enemies_sprite_mask, y
    STA dl_exp
+
    INY
mb_direct_next
    INX
    CPX #MAX_ENEMIES
    BNE mb_direct_loop

    LDA dl_last_on
    BEQ mb_build_end
    ; the 7th enemy
    LDA mb_best
    STA dl_last_line
    LDX mb_top
    LDY mb_hw, x
    TYA
    CLC
    ADC #MUX_FIRST
    STA dl_last_hw
    LDX mb_low
    LDA vs_x, x
    STA dl_last_x
    LDA vs_y, x
    STA dl_last_y
    LDA vs_ptr, x
    STA dl_last_ptr
    LDA vs_msb, x
    BEQ +
    LDA enemies_sprite_mask, y
+
    STA dl_last_msb
    LDA vs_exp, x
    BEQ +
    LDA enemies_sprite_mask, y
+
    STA dl_last_exp
mb_build_end
    RTS

; A sprite at Y is drawn on lines Y+1 .. Y+21 (Y+42 if expanded): first line after it
mb_height
    !byte 22, 43

; virtual sprites, one per enemy slot
vs_x
    !fill MAX_ENEMIES, $00
vs_y
    !fill MAX_ENEMIES, $00
vs_msb                      ; $00 / $01
    !fill MAX_ENEMIES, $00
vs_ptr                      ; sprite pointer ($80 + sprite)
    !fill MAX_ENEMIES, $00
vs_exp                      ; $01 = expanded 2x
    !fill MAX_ENEMIES, $00
vs_on                       ; $01 = visible
    !fill MAX_ENEMIES, $00

; display list
dl_x
    !fill MUX_HW, $00
dl_y
    !fill MUX_HW, $00
dl_ptr
    !fill MUX_HW, $00
dl_on
    !byte $00
dl_msb
    !byte $00
dl_exp
    !byte $00

; 7th enemy: next frame (dl_last) and frame being drawn (mux_last), same layout
dl_last
dl_last_on      !byte $00
dl_last_line    !byte $00
dl_last_hw      !byte $00
dl_last_x       !byte $00
dl_last_y       !byte $00
dl_last_ptr     !byte $00
dl_last_msb     !byte $00
dl_last_exp     !byte $00
DL_LAST_SIZE = * - dl_last
mux_last
mux_on          !byte $00
mux_line        !byte $00
mux_hw          !byte $00
mux_x           !byte $00
mux_y           !byte $00
mux_ptr         !byte $00
mux_msb         !byte $00
mux_exp         !byte $00

; .f_mux_build work variables
mb_low
    !byte $00
mb_top
    !byte $00
mb_best
    !byte $00
mb_rot
    !byte $00
mb_hw
    !fill MAX_ENEMIES, $00
