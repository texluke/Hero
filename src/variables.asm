; Variables

; temporary 
tmp
    !byte $00

tmp_A
    !byte $00

tmp_X
    !byte $00

tmp_Y
    !byte $00

; Room
current_room
    !byte $00

; test: $00 = start from the room in the level header, or a room number
start_room
    !byte $00

refresh_room  ; set to $01 if screen need to be refreshed
    !byte $01

generator_destroyed
    !byte $00

doors_open                  ; $01 = the boss of the level is dead
    !byte $00

exit_open                   ; $01 = the wall on the exit (gate) is down
    !byte $00
boss_gate                   ; <> 0: the boss of this room opens the exit, not the doors
    !byte $00

boss_slot                   ; enemy slot of the boss in this room, $FF = none
    !byte $FF
boss_flash                  ; frames of flashing left after a hit
    !byte $00

; joystick variables
dx 
    !byte $0046
dy 
    !byte $00

button_pressed   
    !byte $00

hero_facing
    !byte $01 ; right

hero_facing_switched
    !byte $00

hero_moved
    !byte $00

no_smokes
    !byte $02

smokes 
    !byte $FF, $FF
    !byte $FF, $FF
    !byte $FF, $FF
    !byte $FF, $FF
    !byte $FF, $FF
smoke_index_in
    !byte $00
smoke_index_out
    !byte $FF

; EXPLOSIONS
explosions
    !byte $00, $00, $00, $00
    !byte $00, $00, $00, $00
    !byte $00, $00, $00, $00
    !byte $00, $00, $00, $00
    !byte $FF

; HERO BULLETS
bullets
    ; active, x, y, char, direction
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00
    !byte $00, $00, $00, $00, $00    
    !byte $FF

bullet_x 
    !byte $00
bullet_y
    !byte $00
bullet_char
    !byte $00
bullet_direction
    !byte $00

; Symbols
current_level               ; start level (1..LEVEL_COUNT)
    !byte $01

; current level, from its header (.f_load_level)
level_w
    !byte $00
level_h
    !byte $00
level_last                  ; number of rooms
    !byte $00
level_enemies
    !word $0000
level_objects
    !word $0000
level_rooms
    !word $0000
level_start                 ; room, X, X msb, Y (a checkpoint changes them)
    !byte $00, $00, $00, $00
room_bits
    !byte $00

sprite_mask
    !byte %00000001    
    !byte %00000010
enemies_sprite_mask     
    !byte %00000100
    !byte %00001000
    !byte %00010000
    !byte %00100000
    !byte %01000000
    !byte %10000000

sprite_clear_mask
    !byte %11111110
    !byte %11111101
enemies_sprite_clear_mask         
    !byte %11111011
    !byte %11110111
    !byte %11101111
    !byte %11011111
    !byte %10111111
    !byte %01111111

enemy_array_index
    !byte $00

enemy_index
    !byte $00

enemy_sprites
    ; two dummy byte to speed up the sprite calculation
    !byte   $00, $00
enemies
    ;       SPRITE  X       Y       MSB     HITS
    !byte   $00,    $00,    $00,    $00,    $00
    !byte   $00,    $00,    $00,    $00,    $00 
    !byte   $00,    $00,    $00,    $00,    $00
    !byte   $00,    $00,    $00,    $00,    $00
    !byte   $00,    $00,    $00,    $00,    $00
    !byte   $00,    $00,    $00,    $00,    $00
    !byte   $00,    $00,    $00,    $00,    $00    ; MAX_ENEMIES rows
    !byte   $FF

enemy_sprite
    !byte $00

enemy_x
    !byte $00

enemy_y
    !byte $00

enemy_msb
    !byte $00

enemy_hits
    !byte $00

enemy_row
    !byte $00

enemy_column
    !byte $00

; per enemy slot (0..MAX_ENEMIES-1)
enemy_kind
    !fill MAX_ENEMIES, $00
enemy_timer
    !fill MAX_ENEMIES, $00
enemy_angle
    !fill MAX_ENEMIES, $00
en_xf
    !fill MAX_ENEMIES, $00
en_yf
    !fill MAX_ENEMIES, $00
en_vxl
    !fill MAX_ENEMIES, $00
en_vxh
    !fill MAX_ENEMIES, $00
en_vyl
    !fill MAX_ENEMIES, $00
en_vyh
    !fill MAX_ENEMIES, $00

; enemy movement work variables
enemy_type
    !byte $00
move_dir
    !byte $00
check_row
    !byte $00
check_col
    !byte $00
check_r0
    !byte $00
check_r1
    !byte $00
check_c0
    !byte $00
check_c1
    !byte $00
new_x
    !byte $00
new_msb
    !byte $00
new_y
    !byte $00
calc_lo
    !byte $00
calc_hi
    !byte $00
new_frac
    !byte $00
move_d
    !byte $00
; aim / velocity work variables
aim_oct
    !byte $00
aim_hi
    !byte $00
aim_dx
    !byte $00
aim_dy
    !byte $00
aim_num
    !byte $00
aim_q
    !byte $00
aim_t
    !byte $00
tmp_vel_lo
    !byte $00
tmp_vel_hi
    !byte $00
rnd_seed
    !byte $5A
aim_token                   ; set when an enemy already aimed in this frame
    !byte $00
spark_on
    !byte $00
spark_r0
    !byte $00
spark_c0
    !byte $00
spark_i
    !byte $00
find_kind_save_y
    !byte $00

; Hero position
; X
hero_x
    !byte $A0

hero_x_msb
    !byte $00

hero_new_x
    !byte $00

hero_new_x_msb
    !byte $00

; Y
hero_y
    !byte $96

hero_new_y
    !byte $00

hero_row
    !byte $00
hero_column
    !byte $00

hero_powerup
    !byte $00


hero_shoot_wait 
    !byte $00



SCRN  = $0400
ScreenRAMRowTableLow
        !byte <SCRN+(40*00),<SCRN+(40*01),<SCRN+(40*02),<SCRN+(40*03),<SCRN+(40*04),<SCRN+(40*05),<SCRN+(40*06),<SCRN+(40*07)
        !byte <SCRN+(40*08),<SCRN+(40*09),<SCRN+(40*10),<SCRN+(40*11),<SCRN+(40*12),<SCRN+(40*13),<SCRN+(40*14),<SCRN+(40*15)
        !byte <SCRN+(40*16),<SCRN+(40*17),<SCRN+(40*18),<SCRN+(40*19),<SCRN+(40*20),<SCRN+(40*21),<SCRN+(40*22),<SCRN+(40*23)
        !byte <SCRN+(40*24)

ScreenRAMRowTableHigh
        !byte >SCRN+(40*00),>SCRN+(40*01),>SCRN+(40*02),>SCRN+(40*03),>SCRN+(40*04),>SCRN+(40*05),>SCRN+(40*06),>SCRN+(40*07)
        !byte >SCRN+(40*08),>SCRN+(40*09),>SCRN+(40*10),>SCRN+(40*11),>SCRN+(40*12),>SCRN+(40*13),>SCRN+(40*14),>SCRN+(40*15)
        !byte >SCRN+(40*16),>SCRN+(40*17),>SCRN+(40*18),>SCRN+(40*19),>SCRN+(40*20),>SCRN+(40*21),>SCRN+(40*22),>SCRN+(40*23)
        !byte >SCRN+(40*24)


; *****************************************************************************
; ** CHAR ATTRIBUTES
; ** One byte of ATTR_xxx flags for every char of the charset.
; ** The engine never checks char codes directly: it reads this table.
; ** For now it is built here; later it can come with the level / charset
; ** (CharPad exports one attribute byte per char).
; *****************************************************************************
char_attr
!for c, 0, 255 {
    !if c = wall {
        !byte ATTR_SOLID_ENEMY | ATTR_SOLID_HERO | ATTR_SOLID_SHOT
    } else if c = barrier {
        !byte ATTR_SOLID_ENEMY | ATTR_SOLID_HERO | ATTR_SOLID_SHOT
    } else if c = door | c = gate {
        !byte ATTR_SOLID_ENEMY | ATTR_SOLID_HERO | ATTR_SOLID_SHOT
    } else if c = powerup {
        !byte ATTR_SOLID_SHOT       ; or the shots would erase it
    } else if c >= CHECK_POST & c < CHECK_END {
        !byte ATTR_SOLID_SHOT
    } else if c = heart | c = map_item {
        !byte ATTR_SOLID_SHOT
    } else {
        !byte $00
    }
}
