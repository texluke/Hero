
; Hero C64
; by Tex, 2024

*= $1000
!bin "../resources/Chubby_Chubby_SID_Chip.sid",,126

TETRON_SPRITES = $0840          ; 4 poses x 6 sprites, up to $0E3F
*= TETRON_SPRITES
!bin "../resources/tetron.bin"
HUD_SPRITES_AT = $0E40          ; 3 sprites, up to $0EFF
!if * > HUD_SPRITES_AT { !error "tetron.bin is too long" }
*= HUD_SPRITES_AT
!source "src/hud_sprites.asm"

*= $2000
!bin "../resources/sprites.bin"

*= $2800
!bin "../resources/hero_charset.bin"
; map chars (src/map.asm): 16 quarter-block chars right after the CharPad
; charset. A char is 2x2 squares of 4x4 pixels: bit 3 = top left,
; 2 = top right, 1 = bottom left, 0 = bottom right.
MAP_Q = $99
!if * > $2800 + MAP_Q * 8 { !error "the charset overlaps the map chars" }
*= $2800 + MAP_Q * 8
!for q, 0, 15 {
    !for r, 0, 3 { !byte ((q >> 3) & 1) * $F0 | ((q >> 2) & 1) * $0F }
    !for r, 0, 3 { !byte ((q >> 1) & 1) * $F0 | (q & 1) * $0F }
}
; char $A9: heart (full energy)
!byte %01100110, %11111111, %11111111, %11111111, %01111110, %00111100, %00011000, 0
; char $AA: door
!fill 8, %01011010
; chars $AB-$BC: enemy shots, 4x4 pixels at 0, 2, 4 (rows, then columns), big and small
!for .s, 0, 1 {
    !for .y, 0, 2 {
        !for .x, 0, 2 {
            !fill .y * 2, 0
            !if .s = 0 {
                !byte %01100000 >> (.x * 2), %11110000 >> (.x * 2), %11110000 >> (.x * 2), %01100000 >> (.x * 2)
            } else {
                !byte 0, %01100000 >> (.x * 2), %01100000 >> (.x * 2), 0
            }
            !fill 4 - .y * 2, 0
        }
    }
}
; chars $BD-$DC: lasers
!bin "../resources/laser_chars.bin"
; chars $DD-$E4: checkpoint
!bin "../resources/checkpoint_chars.bin"
; chars $E5-$F4: jetpack dot, 2x2 pixels at 0, 2, 4, 6 (rows, then columns)
!for .y, 0, 3 {
    !for .x, 0, 3 {
        !fill .y * 2, 0
        !fill 2, %11000000 >> (.x * 2)
        !fill 6 - .y * 2, 0
    }
}
; chars $F5-$F8: map bonus, wall on the exit
!bin "../resources/map_chars.bin"
!if * > $3000 { !error "the charset overlaps the levels" }

; Levels: all packed in memory, one after the other (src/levels/level_N.asm,
; format described there).
; The current one is current_level (variables.asm), read by .f_load_level.
LEVELS      = $3000             ; packed levels, up to CODE
CODE        = $6000             ; game code, up to $BFFF
LEVEL_HEADER = 10               ; bytes before the rooms
ROOM_PACKED = 125               ; 1000 cells, 1 bit each (unpacked: see .f_room_ptr)
ROOM_ROW    = 5                 ; bytes per row
ROOM_FLAGS  = (ROOM_PACKED + 7) / 8
ROOM_BUF    = $CD05             ; the room unpacked last (and the 5 bytes before it)
*= LEVELS
level_1
    !source "src/levels/level_1.asm"
level_2
    !source "src/levels/level_2.asm"
level_3
    !source "src/levels/level_3.asm"
level_4
    !source "src/levels/level_4.asm"
level_5
    !source "src/levels/level_5.asm"
level_6
    !source "src/levels/level_6.asm"
level_7                     ; bonus level X
    !source "src/levels/level_7.asm"
!source "src/ending.asm"
levels_end
!if levels_end > CODE { !error "levels overlap the code: move CODE" }
LEVEL_COUNT = 7
LEVEL_LAST  = 6             ; the last one of the story: it ends with the final text
LEVEL_X     = 7             ; bonus level


*=$0801
!byte $0c,$08,$b5,$07,$9e,$20,$32,$30,$36,$32,$00,$00,$00
jmp main

!set debug = $00
; RELEASE (tools/make_release.sh): public build, without debug keys, room number and
; the white stripes of the raster time. The stripes are still "drawn", in the color of
; the border: the timing of the interrupts must stay the same
!ifdef RELEASE {
LEVEL_KEYS  = $00
ROOM_NUMBER = $00
TIME_COLOR  = border_color
} else {
LEVEL_KEYS  = $01           ; F3 / F5 / F7 change or reload the level (level_keys.asm)
ROOM_NUMBER = $01           ; in the top left corner
TIME_COLOR  = $01
}

*=CODE

border_width_x
    !byte $18

border_width_y
    !byte $32

main    
    ; BASIC ROM off (the game uses only the KERNAL): RAM at $A000-$BFFF for the code
    LDA #$36
    STA $01
    JSR .f_detect_ntsc
    ; set font at $2800
    LDA $D018
    AND #$F1
    ORA #$0A
    STA $D018

    LDA #$00
    STA $dc00

    JSR .f_set_color
    JSR .f_clear

    ; load sprite
    LDA #$81
    STA $07f8

    LDA #$82
    STA $07f9

    ; Configure sprite colors
    LDA #$01         ; Set sprite color to white (color index 15)
    STA $D027        ; Store color information for sprite 0
    STA $D028        ; Store color information for sprite 1
    STA $D029        ; Store color information for sprite 2
    STA $D02A        ; Store color information for sprite 3
    STA $D02B        ; Store color information for sprite 4
    STA $D02C        ; Store color information for sprite 5
    STA $D02D        ; Store color information for sprite 6
    STA $D02E        ; Store color information for sprite 7

    ; Enable high-resolution mode for sprite 0
    LDA $D01C        ; Load current value from VIC-II Control Register 4
    AND #%00000000   ; All sprites highres
    STA $D01C        ; Store modified value back to Control Register 4

    ; Sprites stay disabled on the title screen,
    ; the hero sprite is enabled by .f_start_game
    LDA #$00
    STA $D015

    ; Sprite position
    LDA hero_x
    STA $D000
    STA $D002
    LDA hero_y
    STA $D001
    STA $D003

    ; JSR .f_get_sprite_row_column
    ; LDA #wall
    ; JSR .f_put_char

    ; Title screen
    JSR .f_load_level
    JSR .f_map_init
    JSR .f_eshots_init
    JSR .f_show_title

    lda #$00
    jsr $1000 ; init the music
    cli

    JSR .f_set_irq

    JMP *

.f_set_irq
    sei

    ; How to speed up interrupts disabling kernel
    ; https://codebase64.org/doku.php?id=base:speeding_up_and_optimising_demo_routines
    ; disable kernel
    ; lda #$35
    ; sta $01

    ; disable CIA  interrupt
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d

    ; enable VIC-II to generate raster interrupts
    lda #$01
    sta $D01A

    ; raster line extra bit is msb in $d011
    lda $d011
    and #$7f
    sta $d011
    ; raster line
    lda #$20
    sta $d012

    lda #<.f_game_irq
    ldx #>.f_game_irq
    sta $0314
    stx $0315
    
    cli
    rts

.f_game_irq
    JSR .f_mux_show         ; enemies on the sprites, next raster interrupt
    ASL $d019
    LDA skip_frame          ; NTSC: no logic in 1 frame of 6 (same speed as PAL)
    BEQ game_irq_go
    JMP $ea7e
game_irq_go
    LDA logic_busy
    BEQ +
    JMP $ea7e               ; the logic of the last frame is still running
+
    INC logic_busy
    CLI                     ; from here on raster interrupts can stop the logic

    ; imposta la modalità 40 colonne, azzerando i registri di scroll

    ; LDA $d016
    ; ORA #$08
    ; AND #$f8
    ; STA $d016


    ; JSR .f_draw_bar
    !ifdef debug {
        LDY $d012
        CPY $d012
        BEQ *-3
        LDA #TIME_COLOR
        STA $d020
    }

    ; Title screen / map: the game is paused, music keeps playing
    LDA game_state
    CMP #STATE_PLAYING
    BEQ game_playing
    CMP #STATE_MAP
    BNE +
    JSR .f_map_step
    JMP game_irq_end
+
    JSR .f_title_step
    JMP game_irq_end
game_playing
    LDA game_paused
    BEQ +
    JSR .f_cheat_step       ; P again: go on
    JMP game_irq_end
+
    !if LEVEL_KEYS {
        JSR .f_level_keys   ; debug: F3 / F5 / F7 change or reload the level
    }
    JSR .f_cheat_step
    LDA game_state          ; a code may end the game
    CMP #STATE_PLAYING
    BEQ +
    JMP game_irq_end
+
    LDA game_paused
    BEQ +
    JMP game_irq_end
+
    LDA hero_dying          ; no map while he explodes
    BNE +
    JSR .f_map_key_check    ; F1 opens the map
    BEQ +
    JSR .f_map_open
    JMP game_irq_end
+
    LDX refresh_room
    CPX #$00
    BEQ no_refres_needed
    DEC refresh_room
    JSR .f_clear_all_bullets
    JSR .f_eshots_clear
    JSR .f_flames_reset
    JSR .f_draw_room
    JSR .f_place_objects
    JSR .f_position_enemies
    JSR .f_level_text_show  ; "LEVEL n" in the first room only

no_refres_needed
    JSR .f_level_text_step
    ; check the better order to do that
    
    LDA hero_dying
    BEQ +
    JSR .f_hero_dying_step
    JMP hero_waits
+
    LDA tet_dying           ; the last boss is exploding: nobody moves
    BNE hero_waits
    JSR .f_move_hero
    JSR .f_flame_new
hero_waits
    LDA game_state          ; game over: back to the title
    CMP #STATE_PLAYING
    BEQ +
    JMP game_irq_end
+
    JSR .f_flame_step
    JSR .f_checkpoint_step
    JSR .f_move_bullets

     ; hero shoot any two cycles to reduce number of bullents on the screen
    LDX hero_shoot_wait
    CPX #$02
    BEQ +
    INX
    STX hero_shoot_wait
    JMP ++
+
    LDX #$00
    STX hero_shoot_wait    
    LDA tet_dying
    ORA hero_dying
    BNE ++
    JSR .f_hero_shooting
++   
    
    JSR .f_check_hero_bullets_collision    
    JSR .f_move_enemies    
    JSR .f_tetron_move
    LDA game_state          ; the ending has begun
    CMP #STATE_PLAYING
    BNE game_irq_end
    JSR .f_move_eshots
    JSR .f_check_hero_enemy_collision ; last: it may end the game or change room
            

game_irq_end
    LDA game_state
    CMP #STATE_PLAYING
    BNE +
    JSR .f_mux_build        ; where the enemies are, for the next frame
+
    !ifdef debug {
        LDA #border_color
        STA $d020
    }
    SEI
    DEC logic_busy
    JMP $ea7e

logic_busy                  ; $01 = game logic running
    !byte $00

; ---------- PAL / NTSC ----------
NTSC_SKIP_EVERY = 6         ; NTSC: 1 frame of 6 skipped (60 -> 50 a second)

; Last raster line of the frame: PAL 311 ($137), NTSC 262 or 261 ($106 / $105).
; Read with interrupts off, before the raster interrupts are set
.f_detect_ntsc
    SEI
ntsc_w1
    LDA $D011               ; wait for a line below 256
    BMI ntsc_w1
ntsc_w2
    LDA $D011               ; wait for line 256
    BPL ntsc_w2
ntsc_last
    LDA $D012
    LDX $D011
    BPL ntsc_found          ; the frame has started again
    STA ntsc_frame          ; low byte of the last line seen above 255
    JMP ntsc_last
ntsc_found
    LDX #$00
    LDA ntsc_frame
    CMP #$20                ; PAL $37, NTSC $05-$06
    BCS +
    INX
+
    STX video_ntsc
    LDA #$00
    STA ntsc_frame
    STA skip_frame
    CLI
    RTS

video_ntsc                  ; $01 = NTSC machine
    !byte $00
ntsc_frame                  ; frames counted up to NTSC_SKIP_EVERY
    !byte $00
skip_frame                  ; $01 = this frame has no logic (NTSC)
    !byte $00

.f_boder_irq
    ; first of all: the border opens only if this is written by line $FA
    LDA $d011
    AND #$77  ; set 24 rows mode
    STA $d011 

    ; next interrupt: set it before the HUD, that is over just before line $FF
    ; (setting it on line $FF would lose it, and a whole frame with it)
    LDA #$ff
    STA $d012
    LDA #<.f_end_irq
    LDX #>.f_end_irq
    STA $0314
    STX $0315
    ; reset interrupt
    ASL $d019

    JSR .f_hud_show         ; sprites 3..7 become energy and lives in the border

    !ifdef debug {
        LDA #border_color
        STA $d020
    }
    JMP $ea7e

.f_end_irq
    ; JSR .f_draw_bar

    !ifdef debug {
        LDY $d012
        CPY $d012
        BEQ *-3
        LDA #TIME_COLOR
        STA $d020
    }

    LDA $d011
    AND #$7f
    ORA #$08  ; set 25 rows mode
    STA $d011  
    JSR .f_hero_hide

    ; NTSC (60 frames a second): every 6th frame no music and no game logic,
    ; so that both run 50 times a second as on PAL
    LDA #$00
    STA skip_frame
    LDA video_ntsc
    BEQ ntsc_play
    INC ntsc_frame
    LDA ntsc_frame
    CMP #NTSC_SKIP_EVERY
    BNE ntsc_play
    LDA #$00
    STA ntsc_frame
    INC skip_frame
    JMP ntsc_skip
ntsc_play
    LDX #$03                ; the game logic may be using $FB-$FE
-
    LDA $FB, x
    PHA
    DEX
    BPL -
    jsr $1003	; play
    LDX #$00
-
    PLA
    STA $FB, x
    INX
    CPX #$04
    BNE -
ntsc_skip

    !ifdef debug {
        LDY $d012
        CPY $d012
        BEQ *-3
        LDA #border_color
        STA $d020
    }

    ; set next interrupt
    LDA #$20
    STA $d012
    LDA #<.f_game_irq
    LDX #>.f_game_irq
    STA $0314
    STX $0315

    ; reset interrupt
    ASL $d019

    JMP $ea7e

.f_draw_room
    ; Print room

    LDX current_room
    LDA visited-1, x        ; for the map (the other bits: see map.asm)
    ORA #ROOM_VISITED
    STA visited-1, x
    LDA current_room
    JSR .f_room_ptr
    ; unpack straight to the screen: 8 cells per byte, bit 7 first
    LDA #<SCRN
    STA $FD
    LDA #>SCRN
    STA $FE
    LDX #ROOM_PACKED
draw_room_byte
    LDY #$00
    LDA ($FB), y
    STA room_bits
draw_room_bit
    ASL room_bits
    LDA #empty
    BCC +
    LDA #wall
+
    STA ($FD), y
    INY
    CPY #$08
    BNE draw_room_bit
    LDA $FD
    CLC
    ADC #$08
    STA $FD
    BCC +
    INC $FE
+
    INC $FB
    BNE +
    INC $FC
+
    DEX
    BNE draw_room_byte
    !if ROOM_NUMBER {
    ; debug: room number (2 decimal digits) in the top left corner
    LDA current_room
    LDX #$30                ; tens digit
-
    CMP #10
    BCC +
    SBC #10                 ; carry is set
    INX
    BNE -
+
    STX SCRN
    CLC
    ADC #$30                ; units digit
    STA SCRN+1
    }
    RTS

; A = room (1-based) -> $FB/$FC = its packed data in the current level
; unpacked in ROOM_BUF (format: tools/levels/pack_all.py)
.f_room_ptr
    TAX
    LDA level_rooms         ; one length per room, then the rooms
    STA $FD
    CLC
    ADC level_last
    STA $FB
    LDA level_rooms+1
    STA $FE
    ADC #$00
    STA $FC
    LDY #$00                ; skip the rooms before this one
-
    DEX
    BEQ +
    LDA ($FD), y
    INY
    CLC
    ADC $FB
    STA $FB
    BCC -
    INC $FC
    BNE -                   ; always
+
    LDA $FB                 ; $FB = flags, $FD = bytes different from the one above
    CLC
    ADC #ROOM_FLAGS
    STA $FD
    LDA $FC
    ADC #$00
    STA $FE
    LDX #ROOM_ROW - 1       ; above the first row: walls
    LDA #$FF
-
    STA ROOM_BUF - ROOM_ROW, x
    DEX
    BPL -
    INX                     ; ($00)
    STX room_flag
room_byte
    TXA
    AND #$07
    BNE +
    LDY room_flag
    LDA ($FB), y
    STA room_bits
    INC room_flag
+
    ASL room_bits
    BCS +
    LDA ROOM_BUF - ROOM_ROW, x
    BCC ++                  ; always
+
    LDY #$00
    LDA ($FD), y
    INC $FD
    BNE ++
    INC $FE
++
    STA ROOM_BUF, x
    INX
    CPX #ROOM_PACKED
    BNE room_byte
    LDA #<ROOM_BUF
    STA $FB
    LDA #>ROOM_BUF
    STA $FC
    RTS
room_flag
    !byte $00

; Read the header of level current_level (1-based) from level_table
.f_load_level
    LDA cheat_map
    STA map_full            ; the map bonus is for one level
    ; no room visited yet
    LDX #63
    LDA #$00
-
    STA visited, x
    DEX
    BPL -
    LDX current_level
    DEX
    LDA level_table_lo, x
    STA $FB
    LDA level_table_hi, x
    STA $FC
    LDY #$00
    LDA ($FB), y
    STA level_w
    INY
    LDA ($FB), y
    STA level_h
    TAX
    LDA #$00
    CLC
-
    ADC level_w
    DEX
    BNE -
    STA level_last
    INY
    LDA ($FB), y            ; enemies offset -> address
    CLC
    ADC $FB
    STA level_enemies
    INY
    LDA ($FB), y
    ADC $FC
    STA level_enemies+1
    LDX #$00                ; start room and position of the hero
-
    INY
    LDA ($FB), y
    STA level_start, x
    INX
    CPX #$04
    BNE -
    INY
    LDA ($FB), y            ; objects offset -> address
    CLC
    ADC $FB
    STA level_objects
    INY
    LDA ($FB), y
    ADC $FC
    STA level_objects+1
    LDA #$00
    STA checkpoint_room
    STA checkpoint_touched
    LDA start_room          ; test: start from another room
    BEQ +
    STA level_start
+
    LDA $FB
    CLC
    ADC #LEVEL_HEADER
    STA level_rooms
    LDA $FC
    ADC #$00
    STA level_rooms+1
    RTS

level_table_lo
    !byte <level_1, <level_2, <level_3, <level_4, <level_5, <level_6, <level_7
level_table_hi
    !byte >level_1, >level_2, >level_3, >level_4, >level_5, >level_6, >level_7
level_name                  ; screen code shown after "LEVEL"
    !scr "123456x"

; Put the objects of the current room on the screen, over the walls just drawn:
; entries of 5 bytes (ROOM CHAR ROW COLUMN HEIGHT), $FF at the end.
; CHAR is also the kind of object: powerup is skipped when the hero has it,
; barrier when the generator of the level is destroyed, door when the boss of the
; level is dead, gate when the exit is open, map_item when it was taken in this level, heart when it was taken in
; that room (one heart per room).
.f_place_objects
    LDA #$00
    STA tet_on
    STA tet_dying
    LDA #$00
.f_place_objects_only
    STA object_only
    LDA level_objects
    STA $FB
    LDA level_objects+1
    STA $FC
place_object
    LDY #$00
    LDA ($FB), y
    CMP #$FF
    BNE +
    RTS
+
    CMP current_room
    BNE place_object_next
    STA object_room
    INY
    LDA ($FB), y
    STA object_char
    LDX object_only
    BEQ +
    CMP object_only         ; .f_erase_objects
    BNE place_object_next
    LDA #empty
    STA object_char
    BNE ++                  ; always
+
    JSR .f_object_there
    BNE place_object_next   ; taken / open
++
    INY
    LDA ($FB), y
    TAX                     ; row
    INY
    INY
    LDA ($FB), y
    STA object_height
    DEY
    LDA ($FB), y
    TAY                     ; column
    LDA object_char
    CMP #obj_tetron
    BNE +
    JMP .f_tetron_init      ; alone in his room: no other objects
+
    CMP #obj_checkpoint
    BNE +
    JSR .f_checkpoint_draw
    JMP place_object_next
+
-
    LDA object_char
    JSR .f_put_char         ; keeps X and Y
    INX
    DEC object_height
    BNE -
place_object_next
    LDA $FB
    CLC
    ADC #OBJECT_SIZE
    STA $FB
    BCC +
    INC $FC
+
    JMP place_object

; Object object_char of room object_room -> Z set = it is there, clear = taken / open.
; Keeps Y
.f_object_there
    LDA object_char
    LDX hero_powerup
    CMP #powerup
    BEQ +
    LDX generator_destroyed
    CMP #barrier
    BEQ +
    LDX doors_open
    CMP #door
    BEQ +
    LDX exit_open
    CMP #gate
    BEQ +
    LDX map_full
    CMP #map_item
    BEQ +
    LDX #$00                ; the others: always
    CMP #heart
    BNE +
    LDX object_room
    LDA visited-1, x
    AND #ROOM_HEART_TAKEN
    TAX
+
    CPX #$00
    RTS

OBJECT_SIZE = 5
object_room
    !byte $00
object_char
    !byte $00
object_height
    !byte $00
object_only                 ; $00 = put all the objects, or the char to erase
    !byte $00

; Erase the objects of kind A from the current room (doors / barriers opening now)
.f_erase_objects = .f_place_objects_only

.f_clear
    LDA #$00
    STA $d021
    LDA #border_color
    STA $d020
    
    TAX
    LDA #$00 ; empy char from hero char-set
clrloop
    STA $0400,x
    STA $0500,x
    STA $0600,x
    CPX #$E8
    BCS clear_last_line
    ; LDA $8300, x
    STA $0700, x
clear_last_line
    DEX
    BNE clrloop
    RTS

.f_set_color
    LDA #1
    LDX #0
color_loop
    STA $d800,x
    STA $d800 + 250,x
    STA $d800 + 500,x
    STA $d800 + 750,x
    INX
    CPX #250
    bne color_loop
    RTS

.f_get_shooting_char
    JSR .f_get_hero_sprite_row_column
    ; X
    TXA
    // multiply x 8
    ASL
    ASL
    ASL
    STA tmp_A
    ; y down at least one
    INX
    LDA $D001
    SEC
    SBC border_width_y
    SEC
    SBC tmp_A
    CMP #$04
    BPL add_another_one
    CMP #$02
    BPL set_low_bullet
    ; middle
    JSR .f_get_shooting_char_middle
    JMP get_y
set_low_bullet
    JSR .f_get_shooting_char_low
    JMP get_y
add_another_one             ; the gun is across two rows, or at the top of this one
    INX
    JSR .f_get_shooting_char_high
    JMP get_y
get_y
    ; store char
    STA tmp_A
    LDA hero_facing
    CMP #$01
    BEQ shoot_right
    JMP get_shooting_char_end
shoot_right
    // X (in Y registry!!)
    INY
    INY
    INY
    BCC get_shooting_char_end
get_shooting_char_end
    LDA tmp_A
    RTS

.f_get_shooting_char_high
    LDA hero_powerup
    CMP #$01
    BEQ +
    LDA #bullet_high
    RTS
+    
    LDA hero_facing
    CMP #$01
    BEQ +
    LDA #bullet_high_left_powerup
    RTS
+
    LDA #bullet_high_right_powerup
    RTS

.f_get_shooting_char_middle
    LDA hero_powerup
    CMP #$01
    BEQ +
    LDA #bullet
    RTS
+    
    LDA hero_facing
    CMP #$01
    BEQ +
    LDA #bullet_left_powerup
    RTS
+
    LDA #bullet_right_powerup
    RTS

.f_get_shooting_char_low
    LDA hero_powerup
    CMP #$01
    BEQ +
    LDA #bullet_low
    RTS
+    
    LDA hero_facing
    CMP #$01
    BEQ +
    LDA #bullet_low_left_powerup
    RTS
+
    LDA #bullet_low_right_powerup
    RTS

; The hero at hero_new_x / msb / y: A = $01 if his box (HERO_BOX_xx) is in a solid
; cell. It also takes the objects he touches
.f_check_backgroud_collision
    ; last column: the right side of the box, never outside the screen
    LDA hero_new_x
    SEC
    SBC #24 - HERO_BOX_X1
    TAY
    LDA hero_new_x_msb
    AND #$01
    SBC #$00
    LSR
    TYA
    ROR
    LSR
    LSR
    STA touch_last_col
    ; first column: column 0 while he goes out on the left
    LDA hero_new_x
    SEC
    SBC #24 - HERO_BOX_X0
    TAY
    LDA hero_new_x_msb
    AND #$01
    SBC #$00
    BPL +
    LDA #$00
    TAY
+
    LSR
    TYA
    ROR
    LSR
    LSR
    TAY
    ; rows
    LDA hero_new_y
    SEC
    SBC #50 - HERO_BOX_Y0
    LSR
    LSR
    LSR
    STA touch_first_row
    LDA hero_new_y
    SEC
    SBC #50 - HERO_BOX_Y1
    LSR
    LSR
    LSR
    STA touch_last_row
touch_column
    LDX touch_first_row
touch_cell
    JSR .f_get_char
    JSR .f_char_attr
    AND #ATTR_SOLID_HERO
    BNE touch_solid
    JSR .f_get_char
    CMP #powerup
    BNE +
    LDA #$01
    STA hero_powerup
    BNE touch_take          ; always
+
    CMP #map_item
    BNE +
    INC map_full            ; F1 shows the whole level
    STX tmp_X
    STY tmp_Y
    JSR .f_map_text
    LDX tmp_X
    LDY tmp_Y
    JMP touch_take
+
    CMP #CHECK_POST
    BCC +
    CMP #CHECK_END
    BCS touch_next
    STA checkpoint_touched  ; (<> 0) see .f_checkpoint_step
    BCC touch_next          ; always
+
    CMP #heart
    BNE touch_next
    LDA hero_energy
    CMP #MAX_ENERGY
    BEQ touch_next          ; not needed now: it stays there
    LDA #MAX_ENERGY
    STA hero_energy
    STX tmp_X
    STY tmp_Y
    LDX current_room
    LDA visited-1, x
    ORA #ROOM_HEART_TAKEN
    STA visited-1, x
    JSR .f_hud_update
    LDX tmp_X
    LDY tmp_Y
touch_take
    LDA #empty
    JSR .f_put_char
touch_next
    CPX touch_last_row
    INX                     ; (keeps the carry)
    BCC touch_cell
    CPY touch_last_col
    INY
    BCC touch_column
    ; no collision
    LDA #$00
    RTS
touch_solid
    LDA cheat_walls
    BNE touch_next
hit
    LDA #$01
    RTS
touch_first_row
    !byte $00
touch_last_row
    !byte $00
touch_last_col
    !byte $00

; Include sources
!source "src/bullet.asm"
!source "src/common.asm"
!source "src/const.asm"
!source "src/enemy.asm"
!source "src/eshot.asm"
!source "src/hero.asm"
!source "src/variables.asm"
!source "src/title.asm"
!source "src/info.asm"
!source "src/map.asm"
!source "src/cheats.asm"
!source "src/mux.asm"
!source "src/tetron.asm"
!source "src/hud.asm"
!source "src/checkpoint.asm"
!source "src/flame.asm"
!source "src/level_keys.asm"

!if * > $C000 { !error "the code overlaps the map buffer at $C000 (src/map.asm)" }
