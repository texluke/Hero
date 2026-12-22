; *****************************************************************************
; ** TETRON, the final boss: 48 x 63 pixels = 2 x 3 sprites (resources/tetron.bin,
; ** made by tools/sprites/make_bosses.py), 4 poses.
; **
; ** Four hardware sprites: 2, 3 show the first row and, as soon as it is drawn,
; ** are used again for the third one (.f_tetron_irq); 4, 5 show the second row.
; ** There is a whole row of sprites (21 lines) to do it: no critical timing.
; ** Sprites 6 and 7 are free (his lasers). No other enemy in his room.
; ** He is put in a room by the objects table of the level (kind obj_tetron).
; ** To do: lasers, hits, death.
; *****************************************************************************

TET_W     = 48
TET_H     = 63
TET_COL   = 24                  ; offsets of the sprites
TET_ROW   = 21
TET_LEFT  = 0                   ; poses: facing left / right, back, front
TET_RIGHT = 1
TET_BACK  = 2
TET_FRONT = 3
SPEED_TETRON = 1.60             ; original 2.0 * 0.8 (40 -> 50 fps)

; X = row, Y = column of his top left corner. Called while the room is drawn
.f_tetron_init
    TXA
    ASL
    ASL
    ASL
    CLC
    ADC #50
    STA tet_y
    LDA #$00
    STA tet_xf
    STA tet_yf
    STA tet_x_hi
    TYA
    ASL
    ASL
    ASL
    ROL tet_x_hi
    CLC
    ADC #24
    STA tet_x
    BCC +
    INC tet_x_hi
+
    LDX #TET_EVENTS - 1         ; start with the last event: he stands still
    JSR .f_tetron_event
    INC tet_on
    RTS

; ---------- once per frame ----------
.f_tetron_move
    LDA tet_on
    BNE +
    RTS
+
    DEC tet_wait
    BNE +
    LDX tet_event
    INX
    CPX #TET_EVENTS
    BNE ++
    LDX #$00
++
    JSR .f_tetron_event
+
    LDA tet_moving
    BEQ +
    JSR .f_tetron_move_x
    JSR .f_tetron_move_y
+
    ; look at the hero, but not during the poses
    LDA tet_busy
    BNE +
    LDA hero_x
    SEC
    SBC tet_x
    TAY
    LDA hero_x_msb
    AND #$01
    SBC tet_x_hi
    BMI tet_face_left           ; hero left of his left side
    BNE tet_face_right
    CPY #TET_W / 2 - 12
    BCS tet_face_right
tet_face_left
    LDA #TET_LEFT
    STA tet_pose
    RTS
tet_face_right
    LDA #TET_RIGHT
    STA tet_pose
+
    RTS

; start event X
.f_tetron_event
    STX tet_event
    LDA tet_event_time, x
    STA tet_wait
    LDA tet_event_do, x
    BPL tet_event_pose
    CMP #TET_DO_STOP
    BEQ tet_event_stop
    CMP #TET_DO_BACK
    BEQ tet_event_back
    PHA
    JSR .f_random
    TAY
    PLA
    CMP #TET_DO_LEFT
    BNE +
    TYA                         ; more or less to the left: 32 +- 12
    AND #$0F
    CLC
    ADC #24
    TAY
+
    TYA
tet_event_go
    AND #63
    STA tet_angle
    LDA #$01
    STA tet_moving
    LDA #$00
    STA tet_busy
    LDY tet_angle
    LDA tet_vel_lo, y
    STA tet_vxl
    LDA tet_vel_hi, y
    STA tet_vxh
    TYA                         ; sin(a) = cos(a - 90 degrees)
    SEC
    SBC #16
    AND #63
    TAY
    LDA tet_vel_lo, y
    STA tet_vyl
    LDA tet_vel_hi, y
    STA tet_vyh
    RTS
tet_event_back                  ; opposite direction
    LDA tet_angle
    CLC
    ADC #32
    JMP tet_event_go
tet_event_stop
    LDA #$00
    STA tet_moving
    STA tet_busy
    RTS
tet_event_pose
    STA tet_pose
    LDA #$00
    STA tet_moving
    LDA #$01
    STA tet_busy
    RTS

; ---------- movement: straight line, bounces on the walls ----------
.f_tetron_move_x
    LDA tet_xf
    CLC
    ADC tet_vxl
    STA tet_nf
    LDA tet_x
    ADC tet_vxh
    STA tet_n
    LDA tet_vxh                 ; sign extension (keeps the carry)
    BMI +
    LDA #$00
    BEQ ++
+
    LDA #$FF
++
    ADC tet_x_hi
    STA tet_n_hi
    ; column of the side that goes ahead: (x - 24) / 8
    LDY #0 - 24 & $FF
    LDA tet_vxh
    BMI +
    LDY #TET_W - 1 - 24
+
    STY tet_cell
    LDA tet_n
    LDX tet_n_hi
    CPY #$80
    BCC +
    DEX                         ; negative offset
+
    CLC
    ADC tet_cell
    STA tet_cell
    TXA
    ADC #$00
    LSR                         ; 9 bits -> column
    LDA tet_cell
    ROR
    LSR
    LSR
    STA tet_cell
    ; walls along that side
    LDA tet_y
    SEC
    SBC #50
    LSR
    LSR
    LSR
    TAX
    LDA tet_y
    CLC
    ADC #TET_H - 1 - 50
    LSR
    LSR
    LSR
    STA tet_last
-
    LDY tet_cell
    JSR .f_get_char
    JSR .f_tetron_solid
    BNE +
    INX
    CPX tet_last
    BCC -
    BEQ -
    LDA tet_nf
    STA tet_xf
    LDA tet_n
    STA tet_x
    LDA tet_n_hi
    STA tet_x_hi
    RTS
+
    LDA #$00                    ; bounce
    SEC
    SBC tet_vxl
    STA tet_vxl
    LDA #$00
    SBC tet_vxh
    STA tet_vxh
    RTS

.f_tetron_move_y
    LDA tet_yf
    CLC
    ADC tet_vyl
    STA tet_nf
    LDA tet_y
    ADC tet_vyh
    STA tet_n
    ; row of the side that goes ahead: (y - 50) / 8
    LDY tet_vyh
    BMI +
    CLC
    ADC #TET_H - 1
+
    SEC
    SBC #50
    LSR
    LSR
    LSR
    TAX
    ; walls along that side
    LDA tet_x
    SEC
    SBC #24
    STA tet_cell
    LDA tet_x_hi
    SBC #$00
    LSR
    LDA tet_cell
    ROR
    LSR
    LSR
    STA tet_cell                ; first column
    LDA tet_x
    CLC
    ADC #TET_W - 1 - 24
    STA tet_last
    LDA tet_x_hi
    ADC #$00
    LSR
    LDA tet_last
    ROR
    LSR
    LSR
    STA tet_last
    LDY tet_cell
-
    JSR .f_get_char
    JSR .f_tetron_solid
    BNE +
    INY
    CPY tet_last
    BCC -
    BEQ -
    LDA tet_nf
    STA tet_yf
    LDA tet_n
    STA tet_y
    RTS
+
    LDA #$00                    ; bounce
    SEC
    SBC tet_vyl
    STA tet_vyl
    LDA #$00
    SBC tet_vyh
    STA tet_vyh
    RTS

; A = char -> Z clear = wall for him. Keeps X and Y
.f_tetron_solid
    STY tet_save_y
    TAY
    LDA char_attr, y
    LDY tet_save_y
    AND #ATTR_SOLID_ENEMY
    RTS

; ---------- display list (called by .f_mux_build instead of the enemies) ----
.f_tetron_build
    LDA #%00111100              ; sprites 2..5
    STA dl_on
    LDA #$00
    STA dl_msb
    STA dl_exp
    LDA tet_x
    STA dl_x
    STA dl_x + 2
    CLC
    ADC #TET_COL
    STA dl_x + 1
    STA dl_x + 3
    LDA tet_x_hi
    ADC #$00
    BEQ +
    LDA #%00101000              ; right column
+
    LDY tet_x_hi
    BEQ +
    ORA #%00010100              ; left column
+
    STA dl_msb
    LDA tet_y
    STA dl_y
    STA dl_y + 1
    CLC
    ADC #TET_ROW
    STA dl_y + 2
    STA dl_y + 3
    ADC #TET_ROW                ; (carry clear)
    STA dt_y
    LDA tet_y
    ADC #22                     ; first line after the first row
    STA dt_line
    LDY tet_pose
    LDX tet_pose_ptr, y
    STX dl_ptr
    INX
    STX dl_ptr + 1
    INX
    STX dl_ptr + 2
    INX
    STX dl_ptr + 3
    INX
    STX dt_ptr
    LDA #$01
    STA dt_on
    RTS

; ---------- first row drawn: the same sprites show the third one. Interrupts
; ---------- the game logic: only its own variables ----------
.f_tetron_irq
    LDA mt_ptr
    STA $07F8 + MUX_FIRST
    CLC
    ADC #$01
    STA $07F8 + MUX_FIRST + 1
    LDA mt_y
    STA $D001 + MUX_FIRST * 2
    STA $D003 + MUX_FIRST * 2
    JSR .f_mux_border_irq
    ASL $D019
    JMP $EA7E

; what he does: (value, frames), from the original (steps * 1.25)
TET_DO_LEFT = $80               ; moves to the left, more or less
TET_DO_BACK = $81               ; turns back
TET_DO_ANY  = $82               ; moves in any direction
TET_DO_STOP = $83               ; stands looking at the hero
tet_event_do                    ; ($00..$03 = stands in that pose)
    !byte TET_DO_LEFT, TET_DO_BACK, TET_LEFT, TET_BACK, TET_RIGHT, TET_FRONT, TET_DO_ANY, TET_DO_ANY, TET_DO_STOP
TET_EVENTS = * - tet_event_do
tet_event_time
    !byte 100,         50,          30,       25,       25,        45,        50,         50,         75

tet_pose_ptr
    !for p, 0, 3 { !byte TETRON_SPRITES / 64 + p * 6 }

tet_vel_lo
    +vel_part SPEED_TETRON, 0
tet_vel_hi
    +vel_part SPEED_TETRON, 1

tet_on          !byte $00       ; $01 = he is in this room
tet_x           !byte $00       ; top left corner, sprite coordinates
tet_x_hi        !byte $00
tet_xf          !byte $00
tet_y           !byte $00
tet_yf          !byte $00
tet_vxl         !byte $00
tet_vxh         !byte $00
tet_vyl         !byte $00
tet_vyh         !byte $00
tet_angle       !byte $00
tet_pose        !byte $00
tet_event       !byte $00
tet_wait        !byte $00
tet_moving      !byte $00
tet_busy        !byte $00
tet_n           !byte $00
tet_n_hi        !byte $00
tet_nf          !byte $00
tet_cell        !byte $00
tet_last        !byte $00
tet_save_y      !byte $00

; third row: next frame (dt) and frame being drawn (mt)
dt_on           !byte $00
dt_line         !byte $00
dt_y            !byte $00
dt_ptr          !byte $00
mt_on           !byte $00
mt_line         !byte $00
mt_y            !byte $00
mt_ptr          !byte $00
