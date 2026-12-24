; *****************************************************************************
; ** HUD IN THE LOWER BORDER: energy (left) and lives (right)
; **
; ** Hardware sprites 3..7 show the enemies in the playfield and, below its last
; ** line, the HUD (.f_hud_show, called by .f_boder_irq with the border already
; ** open): 2 sprites for the energy (3 bars each), 3 for the lives.
; ** At line $20 .f_mux_show writes again the enemies, wherever they are: their
; ** positions live in the virtual sprites (src/mux.asm), not in the VIC.
; ** Hero and bubble (0, 1) are not used.
; **
; ** Energy: every bump on a wall and every enemy touched (hero.asm) take one bar,
; ** no bars = one life lost. A heart (objects table) gives all the bars back.
; *****************************************************************************

MAX_ENERGY = 5              ; max 6 (2 sprites of 3 bars)
MAX_LIVES  = 3

HUD_FIRST    = 3            ; first hardware sprite used
HUD_ENERGY_N = 2
HUD_SPRITES  = HUD_ENERGY_N + MAX_LIVES
HUD_KEEP     = (1 << HUD_FIRST) - 1 ; mask of the sprites left alone
HUD_ENERGY_X = 28
HUD_LIVES_X  = 266          ; first life; all of them over 255
HUD_LIVES_DX = 26
HUD_MSB      = ((1 << MAX_LIVES) - 1) << (HUD_FIRST + HUD_ENERGY_N)
HUD_Y        = $FE          ; drawn from line $FF; must stay > HUD_LINE + 1
HUD_LINE     = $FC          ; first line where no enemy is drawn any more

!if HUD_FIRST + HUD_SPRITES != 8 { !error "hud: it must end with sprite 7" }
!if HUD_LIVES_X < 256 { !error "hud: lives under X = 256, wrong MSB" }

; Must be over before line HUD_Y ends: unrolled on purpose
.f_hud_show
    LDA game_state
    CMP #STATE_PLAYING
    BNE hud_show_end
    LDA $D012               ; too late (past line $FF): no HUD in this frame
    CMP #$F8
    BCC hud_late
    ; Y first: enemies being drawn are not affected, Y only starts a sprite
    LDA #HUD_Y
    !for i, 0, HUD_SPRITES - 1 {
        STA $D001 + (HUD_FIRST + i) * 2
    }
    ; wait for the end of the enemies
    LDA #HUD_LINE
-
    CMP $D012
    BEQ +
    BCS -
+
    LDA hud_ptr
    STA $07F8 + HUD_FIRST
    LDA hud_ptr + 1
    STA $07F8 + HUD_FIRST + 1
    LDA #$80 + sprite_life
    !for i, HUD_ENERGY_N, HUD_SPRITES - 1 {
        STA $07F8 + HUD_FIRST + i
    }
    !for i, 0, HUD_ENERGY_N - 1 {
        LDA #HUD_ENERGY_X + i * 24
        STA $D000 + (HUD_FIRST + i) * 2
    }
    !for i, 0, MAX_LIVES - 1 {
        LDA #<(HUD_LIVES_X + i * HUD_LIVES_DX)
        STA $D000 + (HUD_FIRST + HUD_ENERGY_N + i) * 2
    }
    LDA $D010
    AND #HUD_KEEP
    ORA #HUD_MSB
    STA $D010
    LDA $D017
    AND #HUD_KEEP
    STA $D017
    LDA $D01D
    AND #HUD_KEEP
    STA $D01D
    LDA $D015
    AND #%00000011          ; no enemy after this line (see .f_hero_hide)
    ORA hud_on
    STA $D015
hud_show_end
    RTS
hud_late
    LDA $D015
    AND #%00000011
    STA $D015
    RTS

; hero_energy / hero_lives -> what .f_hud_show has to show
.f_hud_update
    LDX hero_energy
    LDA hud_energy_ptr_1, x
    STA hud_ptr
    LDA hud_energy_ptr_2, x
    STA hud_ptr + 1
    LDY hero_lives
    LDA hud_energy_on, x
    ORA hud_lives_on, y
    STA hud_on
    RTS

; New game: full energy and lives, hero at the start of the level
.f_hero_new_game
    LDA #MAX_LIVES
    STA hero_lives
    LDA #$00
    STA hero_powerup
    STA generator_destroyed
    STA doors_open
    STA exit_open
    JSR .f_load_level       ; also forgets the visited rooms
    ; fall through

; Full energy, hero at the start position in the start room
.f_hero_restart
    LDA #MAX_ENERGY
    STA hero_energy
    JSR .f_hud_update
    LDA level_start
    STA current_room
    LDA #$01
    STA refresh_room        ; draw the room and place the enemies
    LDA #$00
    STA hero_bumped
    STA hero_dying
    LDA hero_facing
    ORA #$80
    STA $07F8               ; his sprite again, after the explosion
    LDA #$01
    STA hero_safe           ; no more blinking (and the sprite is on again)
    LDA level_start + 1
    STA hero_x
    STA $D000
    STA $D002
    LDA level_start + 3
    STA hero_y
    STA $D001
    STA $D003
    SEI
    LDA $D010
    AND #%11111100
    LDX level_start + 2
    STX hero_x_msb
    BEQ +
    ORA #%00000011
+
    STA $D010
    CLI
    RTS

; The hero touches a wall (called every frame while pushing against it):
; only the first contact takes one bar
.f_hero_bump
    LDA hero_bumped
    BNE hero_bump_end
    INC hero_bumped
    LDA hero_safe
    ORA cheat_safe
    BNE hero_bump_end       ; just hurt by an enemy
    DEC hero_energy
    BEQ .f_hero_dies
    JMP .f_hud_update
hero_bump_end
    RTS

; As in the original: one life less at once, he explodes where he is and the room
; goes on without him for a while; then .f_hero_dying_step puts him back
.f_hero_dies
    DEC hero_lives
    LDA #HERO_DYING
    STA hero_dying
    LDA #$01
    STA hero_safe           ; shots go through him
    LDA #$80 + sprite_exposion_frame_1
    STA $07F8
    SEI
    LDA $D015
    AND #%11111100          ; no bubble
    ORA #%00000001          ; he may have been blinking
    STA $D015
    CLI
    JMP .f_hud_update

; Every frame while hero_dying <> 0, instead of .f_move_hero
.f_hero_dying_step
    LDA hero_dying
    CMP #$01
    BEQ hero_dying_end
    DEC hero_dying
    LDX #$80 + sprite_exposion_frame_2
    CMP #HERO_DYING - DYING_FRAME + 1
    BEQ +
    INX
    CMP #HERO_DYING - DYING_FRAME * 2 + 1
    BEQ +
    CMP #HERO_DYING - DYING_FRAME * 3 + 1
    BNE ++
    SEI                     ; the explosion is over: nothing to see
    LDA $D015
    AND #%11111110
    STA $D015
    CLI
    RTS
+
    STX $07F8
++
    RTS
hero_dying_end
    LDA tet_dying           ; his last shot has killed the last boss: he has won,
    BNE ++                  ; wait for the ending
    LDA hero_lives
    BEQ +
    JSR .f_hero_restart
    LDA #HERO_SAFE
    STA hero_safe
    SEI
    LDA $D015
    ORA #%00000001
    STA $D015
    CLI
++
    RTS
+
    STA hero_dying          ; ($00)
    JMP .f_show_title       ; game over
HERO_DYING  = 50            ; frames from the death to the new life (1 second)
DYING_FRAME = 5             ; frames for each picture of the explosion

; first / second energy sprite for 0..6 bars (off when they have none)
hud_energy_ptr_1
    !byte ptr_energy_1, ptr_energy_1, ptr_energy_2
    !byte ptr_energy_3, ptr_energy_3, ptr_energy_3, ptr_energy_3
hud_energy_ptr_2
    !byte ptr_energy_1, ptr_energy_1, ptr_energy_1, ptr_energy_1
    !byte ptr_energy_1, ptr_energy_2, ptr_energy_3
hud_energy_on
    !byte 0, 1 << HUD_FIRST, 1 << HUD_FIRST, 1 << HUD_FIRST
    !byte 3 << HUD_FIRST, 3 << HUD_FIRST, 3 << HUD_FIRST
; 0..MAX_LIVES lives, against the right side
hud_lives_on
    !for i, 0, MAX_LIVES { !byte ($FF00 >> i) & $FF }

hero_energy
    !byte MAX_ENERGY
hero_lives
    !byte MAX_LIVES
hero_dying                  ; <> 0: exploded, frames left before the new life
    !byte $00
hero_bumped                 ; $01 = still touching the wall of the last bump
    !byte $00
hud_ptr
    !byte $00, $00
hud_on                      ; $D015 bits of the HUD sprites
    !byte $00
