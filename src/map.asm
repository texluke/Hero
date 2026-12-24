; *****************************************************************************
; ** MAP (F1): stylized map of the current level
; **
; ** Every room becomes 5x3 chars = 10x6 "pixels" made of quarter-block chars
; ** (MAP_Q.., generated in main.asm right after the charset). One pixel covers
; ** 4 columns (half a packed byte) and 4-5 rows of the room: it is set when at
; ** least 4 walls (a full line);
; ** border pixels follow only the border line, so the doors show. Only visited rooms are shown, one per
; ** frame (the music never stops), the current room blinks.
; ** With the map bonus (map_full) the rooms not visited yet are shown too, darker, and
; ** the objects still there, the generator and the boss blink over the walls (marks).
; ** The game is paused while the map is open; F1 again closes it.
; *****************************************************************************

MAP_RW = 5                  ; chars per room on the map
MAP_SAVE = $C000            ; copy of the game screen while the map is open (1000 bytes)
map_walls_hi = $C400        ; walls (set bits) in the high nibble of a byte (256 bytes)
map_walls_lo = $C500        ; walls in the low nibble (256 bytes), built by .f_map_init

; Build the wall count tables (once at startup)
.f_map_init
    LDX #$00
-
    TXA
    AND #$0F
    TAY
    LDA map_nibble_walls, y
    STA map_walls_lo, x
    TXA
    LSR
    LSR
    LSR
    LSR
    TAY
    LDA map_nibble_walls, y
    STA map_walls_hi, x
    INX
    BNE -
    STX map_key_down        ; X = 0
    RTS
map_nibble_walls
    !byte 0, 1, 1, 2, 1, 2, 2, 3, 1, 2, 2, 3, 2, 3, 3, 4
MAP_RH = 3
MAP_PH_SAVE2 = 1            ; map_phase: frames of opening / closing (0 = map shown)
MAP_PH_CLEAR = 2
MAP_PH_CLOSE = 3
MAP_EDGE_THRESHOLD = 3      ; walls (of 4-5 border cells) to draw a border pixel
MAP_THRESHOLD = 4           ; walls in a pixel (4 x 4 or 4 x 5 cells) to draw it

; F1 = keyboard row 0 (port A bit 0 low), column 4 ($DC01 bit 4, 0 = pressed).
; The joystick in port 2 shares port A: the key is read only while it is idle.
; Out: A = 1 (Z clear) on a new press, A = 0 otherwise
.f_map_key_check
    LDA $DC00
    TAX                     ; idle value of port A, restored below
    AND #%00011111
    CMP #%00011111
    BNE map_key_none        ; joystick in use
    LDA #%11111110
    STA $DC00
    LDA $DC01
    STX $DC00
    AND #%00010000
    BNE map_key_up
    LDA map_key_down
    BNE map_key_none        ; still held down
    LDA #$01
    STA map_key_down
    RTS
map_key_up
    LDA #$00
    STA map_key_down
map_key_none
    LDA #$00
    RTS

; Open the map: pause the game, clear the screen, start drawing the rooms
.f_map_open
    LDA #STATE_MAP
    STA game_state
    LDA $D015
    STA map_saved_d015
    LDA #$00
    STA $D015
    ; save the game screen (restored on close: no redraw, objects keep their state).
    ; Spread over 3 frames to stay inside the frame budget: first half now,
    ; second half and then the empty screen in the next frames (map_phase)
    LDX #249
-
    LDA SCRN, x
    STA MAP_SAVE, x
    LDA SCRN+250, x
    STA MAP_SAVE+250, x
    DEX
    CPX #$FF
    BNE -
    LDA #MAP_PH_SAVE2
    STA map_phase
    ; map origin: x0 = (40 - 5W) / 2, y0 = 1 + (24 - 3H) / 2
    LDA level_w
    ASL
    ASL
    CLC
    ADC level_w
    STA map_tmp
    LDA #40
    SEC
    SBC map_tmp
    LSR
    STA map_x0
    LDA level_h
    ASL
    CLC
    ADC level_h
    STA map_tmp
    LDA #24
    SEC
    SBC map_tmp
    LSR
    CLC
    ADC #$01
    STA map_y0
    ; rooms to scan: W*H, map_end = W*H + 1
    LDA #$01
    LDX level_h
-
    CLC
    ADC level_w
    DEX
    BNE -
    STA map_end
    ; position of the current room: gx = (room-1) mod W, gy = (room-1) div W
    LDA map_x0
    STA map_cur_col
    LDA map_y0
    STA map_cur_row
    LDA current_room
    SEC
    SBC #$01
-
    CMP level_w
    BCC +
    SBC level_w             ; carry is set
    TAX
    LDA map_cur_row
    CLC
    ADC #MAP_RH
    STA map_cur_row
    TXA
    JMP -
+
    TAX                     ; gx
    BEQ +
-
    LDA map_cur_col
    CLC
    ADC #MAP_RW
    STA map_cur_col
    DEX
    BNE -
+
    ; start from room 1
    LDA #$01
    STA map_room
    LDA #$00
    STA map_gx
    STA map_blink_t
    STA map_marked
    STA mark_n
    LDA map_x0
    STA map_col
    LDA map_y0
    STA map_row
    RTS

; Called by the game IRQ every frame while the map is open
.f_map_step
    LDA map_phase
    BEQ map_step_keys
    CMP #MAP_PH_SAVE2
    BNE +
    ; second frame after opening: second half of the game screen
    LDX #249
-
    LDA SCRN+500, x
    STA MAP_SAVE+500, x
    LDA SCRN+750, x
    STA MAP_SAVE+750, x
    DEX
    CPX #$FF
    BNE -
    LDA #MAP_PH_CLEAR
    STA map_phase
    RTS
+
    CMP #MAP_PH_CLEAR
    BEQ +
    JMP .f_map_close_end
+
    ; third frame after opening: empty screen and title "LEVEL n"
    LDA #$00
    STA map_phase
    LDX #$00
    LDA #empty
-
    STA SCRN, x
    STA SCRN+$100, x
    STA SCRN+$200, x
    STA SCRN+$2E8, x
    INX
    BNE -
    LDX #$05
-
    LDA map_title, x
    STA SCRN+17, x
    DEX
    BPL -
    LDX current_level
    LDA level_name-1, x
    STA SCRN+23
    RTS
map_step_keys
    JSR .f_map_key_check
    BEQ map_draw_next
    JMP .f_map_close
map_draw_next
    ; skip the rooms not visited yet, draw at most one room per frame
    LDA map_room
    CMP map_end
    BEQ map_marks
    TAX
    LDA visited-1, x
    ORA map_full
    BEQ map_skip_room
    JSR .f_map_room
    LDX map_room
    LDA visited-1, x
    BNE +
    LDA #MAP_DIM
    LDX map_col
    LDY map_row
    JSR .f_map_color
+
    JSR .f_map_advance
    JMP map_blink
map_skip_room
    JSR .f_map_advance
    JMP map_draw_next
map_marks
    ; all the rooms are there: one frame to find the objects, one for the enemies
    LDA map_full
    BEQ map_blink
    LDA map_marked
    CMP #$02
    BEQ map_blink
    INC map_marked
    TAX
    BNE +
    JSR .f_mark_objects
    JMP map_blink
+
    JSR .f_mark_enemies
map_blink
    ; the current room blinks (white / yellow)
    INC map_blink_t
    LDA map_blink_t
    AND #$0F
    BNE map_step_end
    LDA map_blink_t
    AND #$10
    BEQ +
    LDA #$07
    JSR .f_map_color_current
    JMP .f_marks_blink
+
    LDA #$01
    JSR .f_map_color_current
    JMP .f_marks_blink
map_step_end
    RTS

; Close the map: put back the game screen (2 frames) and go on playing
; (enemies and objects keep their state)
.f_map_close
    LDA #$01                ; the whole colour RAM is white in the game
    JSR .f_map_color_current
    LDA map_full
    BEQ +
    JSR .f_set_color
+
    LDX #249
-
    LDA MAP_SAVE, x
    STA SCRN, x
    LDA MAP_SAVE+250, x
    STA SCRN+250, x
    DEX
    CPX #$FF
    BNE -
    LDA #MAP_PH_CLOSE
    STA map_phase
    RTS
.f_map_close_end
    LDX #249
-
    LDA MAP_SAVE+500, x
    STA SCRN+500, x
    LDA MAP_SAVE+750, x
    STA SCRN+750, x
    DEX
    CPX #$FF
    BNE -
    LDA #$00
    STA map_phase
    LDA #STATE_PLAYING
    STA game_state
    LDA map_saved_d015
    STA $D015
    RTS

; Next room on the map grid
.f_map_advance
    INC map_room
    LDA map_col
    CLC
    ADC #MAP_RW
    STA map_col
    INC map_gx
    LDA map_gx
    CMP level_w
    BNE +
    LDA #$00
    STA map_gx
    LDA map_x0
    STA map_col
    LDA map_row
    CLC
    ADC #MAP_RH
    STA map_row
+
    RTS

; Draw room map_room at map_col / map_row (about 6000 cycles: one room per frame)
.f_map_room
    LDA map_room
    JSR .f_room_ptr
    LDY #$00                ; offset in the packed room (0..124)
    LDX #$00                ; pixel row (0..5)
map_px_row
    STX map_py
    LDA #$00
    !for k, 0, 9 { STA map_c+k }
    LDA map_row_cells, x    ; room rows in this pixel row (4 or 5)
    STA map_b
    CLC                     ; counts stay small: ADC never sets the carry
map_room_row
    !for j, 0, 4 {          ; 5 bytes = 40 cells, 2 pixels per byte
        LDA ($FB), y
        INY
        TAX
        LDA map_walls_hi, x
        ADC map_c+j*2
        STA map_c+j*2
        LDA map_walls_lo, x
        ADC map_c+j*2+1
        STA map_c+j*2+1
    }
    DEC map_b
    BNE map_room_row
    ; pixel = 1 when it holds at least 4 walls (one full line: a border row or column)
    LDX map_py
    LDA #MAP_THRESHOLD
    STA map_tmp
    LDA map_row_base4, x    ; first pixel of this pixel row (py * 10)
    TAX
    STY map_r               ; Y = offset in the packed room
    LDY #$00
-
    LDA map_c, y
    CMP map_tmp
    LDA #$00
    ROL
    STA map_acc, x
    INX
    INY
    CPY #10
    BNE -
    LDY map_r
    LDX map_py
    INX
    CPX #$06
    BEQ +
    JMP map_px_row
+
    ; the pixels on the room border show its openings: they follow only the
    ; border line (row 0 / 24, column 0 / 39), lit when most of it is wall
    LDA #0                  ; top: row 0 -> pixels 0..9
    LDX #0
    JSR .f_map_edge_row
    LDA #120                ; bottom: row 24 -> pixels 50..59
    LDX #50
    JSR .f_map_edge_row
    LDX #$00                ; left / right: column 0 / 39 of every pixel row
map_edge_py
    STX map_py
    LDA #$00
    STA map_c               ; walls in column 0
    STA map_c+1             ; walls in column 39
    LDA map_row_base4, x    ; py * 10 = offset of the first room row (row * 5)
    ASL
    TAY
    LDA map_row_cells, x
    STA map_tmp
-
    LDA ($FB), y
    ASL                     ; bit 7 = column 0
    LDA map_c
    ADC #$00
    STA map_c
    INY
    INY
    INY
    INY
    LDA ($FB), y
    LSR                     ; bit 0 = column 39
    LDA map_c+1
    ADC #$00
    STA map_c+1
    INY
    DEC map_tmp
    BNE -
    LDY map_row_base4, x
    LDA map_c
    CMP #MAP_EDGE_THRESHOLD
    LDA #$00
    ROL
    STA map_acc, y
    LDA map_c+1
    CMP #MAP_EDGE_THRESHOLD
    LDA #$00
    ROL
    STA map_acc+9, y
    INX
    CPX #$06
    BNE map_edge_py
    ; 5 x 3 quarter-block chars
    LDA #$00
    STA map_r
map_chr_row
    LDA map_row
    CLC
    ADC map_r
    TAX
    LDA ScreenRAMRowTableLow, x
    CLC
    ADC map_col
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    ADC #$00
    STA $FE
    LDX map_r
    LDA map_chr_first, x    ; first pixel of the 2 pixel rows of this char row
    TAX
    LDY #$00
map_chr
    LDA map_acc, x          ; top left
    ASL
    ORA map_acc+1, x        ; top right
    ASL
    ORA map_acc+10, x       ; bottom left
    ASL
    ORA map_acc+11, x       ; bottom right
    CLC
    ADC #MAP_Q
    STA ($FD), y
    INX
    INX
    INY
    CPY #MAP_RW
    BNE map_chr
    INC map_r
    LDA map_r
    CMP #MAP_RH
    BNE map_chr_row
    RTS

; Border row of the room: A = offset of the row in the packed room, X = its
; first pixel; a pixel (4 cells) is lit with at least MAP_EDGE_THRESHOLD walls
.f_map_edge_row
    STA map_r
    STX map_b
    LDA #$05
    STA map_tmp
-
    LDY map_r
    LDA ($FB), y
    TAX
    LDY map_b
    LDA map_walls_hi, x
    CMP #MAP_EDGE_THRESHOLD
    LDA #$00
    ROL
    STA map_acc, y
    LDA map_walls_lo, x
    CMP #MAP_EDGE_THRESHOLD
    LDA #$00
    ROL
    STA map_acc+1, y
    INC map_r
    INC map_b
    INC map_b
    DEC map_tmp
    BNE -
    RTS

; A = colour of the current room on the map (colour RAM = screen + $D400)
.f_map_color_current
    LDX map_cur_col
    LDY map_cur_row
; the same for the room drawn at column X, row Y
.f_map_color
    STX map_color_col
    STY map_color_row
    STA map_tmp
    LDA #$00
    STA map_r
-
    LDA map_color_row
    CLC
    ADC map_r
    TAX
    LDA ScreenRAMRowTableLow, x
    CLC
    ADC map_color_col
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    ADC #$D4
    STA $FE
    LDA map_tmp
    LDY #MAP_RW-1
--
    STA ($FD), y
    DEY
    BPL --
    INC map_r
    LDA map_r
    CMP #MAP_RH
    BNE -
    RTS

; --- marks (map bonus) ---------------------------------------------------------
; A mark is one char on the map, that blinks over the walls: 8 columns and 8 rows of
; the room (the last ones 9). If two of them meet, the second one moves aside.

; Objects of the level that are still there
.f_mark_objects
    LDA level_objects
    STA $FB
    LDA level_objects+1
    STA $FC
mark_object
    LDY #$00
    LDA ($FB), y
    CMP #$FF
    BEQ mark_end
    STA object_room
    INY
    LDA ($FB), y
    STA object_char
    JSR .f_object_there
    BNE mark_object_next
    LDX #MARK_KINDS - 1
-
    LDA mark_object_kind, x
    CMP object_char
    BEQ +
    DEX
    BPL -
    BMI mark_object_next    ; always: no mark for it
+
    LDA mark_object_char, x
    STA mark_char
    LDY #$04
    LDA ($FB), y            ; middle row
    LSR
    LDY #$02
    CLC
    ADC ($FB), y
    LSR
    LSR
    LSR
    STA mark_row
    INY
    LDA ($FB), y
    LSR
    LSR
    LSR
    STA mark_col
    JSR .f_mark_add
mark_object_next
    LDA $FB
    CLC
    ADC #OBJECT_SIZE
    STA $FB
    BCC mark_object
    INC $FC
    BNE mark_object         ; always
mark_end
    RTS

; Generator and boss, from the enemies of the level
.f_mark_enemies
    LDA level_enemies
    STA $FB
    LDA level_enemies+1
    STA $FC
mark_room
    LDY #$00
    LDA ($FB), y
    CMP #$FF
    BEQ mark_end
    STA object_room
    INY
    LDA ($FB), y
    STA mark_left
    LDA #$02
mark_enemy_next
    CLC
    ADC $FB
    STA $FB
    BCC +
    INC $FC
+
    LDA mark_left
    BEQ mark_room
    DEC mark_left
    LDX doors_open
    LDY #$04
    LDA ($FB), y
    BMI +                   ; the boss of the level
    LDX exit_open
    ASL
    BMI +                   ; the one that opens the exit
    LDY #$00
    LDA ($FB), y
    CMP #generator
    BNE mark_enemy_no
    LDX generator_destroyed
    LDA #mark_generator
    BNE ++                  ; always
+
    LDA #mark_boss
++
    CPX #$00
    BNE mark_enemy_no       ; dead
    STA mark_char
    LDY #$01                ; middle of an expanded sprite: X = X - 24 + 24
    LDA ($FB), y
    ASL
    ROL
    ROL
    AND #$03                ; X / 64
    STA mark_col
    LDY #$03
    LDA ($FB), y
    BEQ +
    LDA mark_col
    ORA #$04
    STA mark_col
+
    LDY #$02                ; Y - 50 + 21
    LDA ($FB), y
    SEC
    SBC #50 - 21
    ASL
    ROL
    ROL
    AND #$03
    STA mark_row
    JSR .f_mark_add
mark_enemy_no
    LDA #ENEMY_ENTRY
    JMP mark_enemy_next

; One more mark: mark_char at mark_col, mark_row of room object_room. Keeps $FB / $FC
.f_mark_add
    LDX mark_n
    CPX #MARK_MAX
    BCC +
    RTS
+
    LDA mark_col
    CMP #MAP_RW
    BCC +
    LDA #MAP_RW - 1
    STA mark_col
+
    LDA mark_row
    CMP #MAP_RH
    BCC +
    LDA #MAP_RH - 1
+
    CLC
    ADC map_y0
    STA mark_row
    LDA object_room         ; position of the room
    SEC
    SBC #$01
-
    CMP level_w
    BCC +
    SBC level_w
    TAX
    LDA mark_row
    CLC
    ADC #MAP_RH
    STA mark_row
    TXA
    JMP -
+
    STA mark_left_col
    ASL
    ASL
    ADC mark_left_col       ; (carry clear) MAP_RW = 5
    ADC map_x0
    STA mark_left_col
    LDA #MAP_RW             ; places to try
    STA mark_try
mark_place
    LDX mark_row
    LDA mark_left_col
    CLC
    ADC mark_col
    ADC ScreenRAMRowTableLow, x
    STA $FD
    LDA ScreenRAMRowTableHigh, x
    ADC #$00
    STA $FE
    LDX mark_n
-
    DEX
    BMI mark_free
    LDA mark_lo, x
    CMP $FD
    BNE -
    LDA mark_hi, x
    CMP $FE
    BNE -
    LDX mark_col            ; there is another one here: next column
    INX
    CPX #MAP_RW
    BNE +
    LDX #$00
+
    STX mark_col
    DEC mark_try
    BNE mark_place
    RTS                     ; no room for it
mark_free
    LDX mark_n
    LDA $FD
    STA mark_lo, x
    LDA $FE
    STA mark_hi, x
    LDA mark_char
    STA mark_chars, x
    LDY #$00
    LDA ($FD), y
    STA mark_walls, x
    LDY object_room
    LDA visited-1, y
    BEQ +
    LDA #$01
    BNE ++                  ; always
+
    LDA #MAP_DIM
++
    STA mark_colors, x
    INC mark_n
    RTS

; Marks (white) or walls, following the blink of the current room
.f_marks_blink
    LDX mark_n
marks_next
    DEX
    BMI marks_end
    LDA mark_lo, x
    STA $FD
    LDA mark_hi, x
    STA $FE
    LDA map_blink_t
    AND #$10
    BEQ +
    LDA #$01
    STA map_tmp
    LDA mark_chars, x
    JMP ++
+
    LDA mark_colors, x
    STA map_tmp
    LDA mark_walls, x
++
    LDY #$00
    STA ($FD), y
    LDA $FE
    CLC
    ADC #$D4                ; colour RAM
    STA $FE
    LDA map_tmp
    STA ($FD), y
    JMP marks_next
marks_end
    RTS

ENEMY_ENTRY = 5             ; bytes per enemy in the level block
MARK_KINDS = 5
mark_object_kind
    !byte powerup, barrier, door, heart, obj_checkpoint
mark_object_char            ; the same chars as in the rooms, C for the checkpoint
    !byte powerup, barrier, door, heart, $03

; --- tables ------------------------------------------------------------------
map_title                   ; "LEVEL "
    !byte $0C, $05, $16, $05, $0C, empty
; first pixel of every pixel row (pixel row * 10)
; pixel rows: room rows 0-3, 4-7, 8-11, 12-15, 16-19, 20-24
map_row_base4
    !byte 0, 10, 20, 30, 40, 50
; room rows in every pixel row
map_row_cells
    !byte 4, 4, 4, 4, 4, 5
; first pixel of every char row (2 pixel rows of 10)
map_chr_first
    !byte 0, 20, 40
    !for i, 0, 255 { !byte ((i>>3)&1)+((i>>2)&1)+((i>>1)&1)+(i&1) }

; --- variables (RAM at $C600, outside the program) ---
ROOM_VISITED     = $01
ROOM_HEART_TAKEN = $02
visited      = $C600        ; 64 bytes, ROOM_xxx bits (index room-1), cleared by .f_load_level
map_acc      = $C640        ; 60 bytes: pixels of the room (10 x 6)
map_c        = $C67C        ; 10 bytes: wall count of the pixels of the current pixel row
map_key_down = $C690        ; cleared by .f_map_init
map_saved_d015 = $C691
map_x0       = $C692
map_y0       = $C693
map_end      = $C694
map_room     = $C695
map_gx       = $C696
map_col      = $C697
map_row      = $C698
map_cur_col  = $C699
map_cur_row  = $C69A
map_blink_t  = $C69B
map_tmp      = $C69C
map_r        = $C69D
map_b        = $C69E
map_py       = $C69F
map_phase    = $C6A0
map_full     = $C6A1        ; $01 = the map bonus of this level is taken (cleared by .f_load_level)
map_marked   = $C6A2        ; steps done to find the marks (2 = all)
map_color_col = $C6A3
map_color_row = $C6A4
mark_n       = $C6A5        ; marks on the map
mark_char    = $C6A6        ; the one being added
mark_col     = $C6A7
mark_row     = $C6A8
mark_left    = $C6A9
mark_left_col = $C6AA
mark_try     = $C6AB
MARK_MAX     = 32
mark_lo      = $CD90        ; per mark, after ROOM_BUF: screen address
mark_hi      = mark_lo + MARK_MAX
mark_chars   = mark_lo + MARK_MAX * 2
mark_walls   = mark_lo + MARK_MAX * 3   ; what is under it, and its colour
mark_colors  = mark_lo + MARK_MAX * 4
MAP_DIM      = $0C          ; colour of the rooms not visited yet (grey)
