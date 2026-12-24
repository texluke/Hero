; enemies sprites
drone_inactive = $08
drone_left = $09
drone_right = $09
reaver_inactive = $0A
reaver_left = $0B
reaver_right = $0C
crusher_inactive = $0D
crusher_left = $0E
crusher_right = $0E
hunter_inactive = $0F
hunter_left = $10
hunter_right = $11
generator = $12
summoner = $13
generator_2 = $1C            ; second picture, only as sprite pointer
annihilator_inactive = $14
annihilator_blink = $15
annihilator_left = $16
annihilator_right = $17
sprite_life = $05            ; helmet
sprite_exposion_frame_1 = $18
sprite_exposion_frame_2 = $19
sprite_exposion_frame_3 = $1A
sprite_enemy_killed = $1B

; game states
STATE_TITLE   = 0
STATE_PLAYING = 1
STATE_MAP     = 2

; enemies array: SPRITE, X, Y, MSB, HITS
ENEMY_ROW_SIZE = 5
MAX_ENEMIES = 7              ; 6 hardware sprites, see src/mux.asm

; char attributes (flags in char_attr, one byte per char)
ATTR_SOLID_ENEMY = %00000001   ; enemies cannot cross it
ATTR_SOLID_HERO  = %00000010   ; hero cannot cross it
ATTR_SOLID_SHOT  = %00000100   ; bullets stop on it
ATTR_DEADLY      = %00001000   ; touching it kills the hero

; enemy directions
DIR_NONE  = 0
DIR_LEFT  = 1
DIR_RIGHT = 2
DIR_UP    = 3
DIR_DOWN  = 4


; bullet chars
bullet_high = $46
bullet = $47
bullet_low = $48

bullet_high_right_powerup = $49
bullet_right_powerup = $4A
bullet_low_right_powerup = $4B

bullet_high_left_powerup = $4C
bullet_left_powerup = $4D
bullet_low_left_powerup = $4E

; explosion char
explosion_frame_1 = $4F
explosion_frame_2 = $50
explosion_frame_3 = $51
exploxion_end = $52

; bullet types
free_bullet = $00
active_bullet = $01
exploded_bullet = $02

; level 
empty = $3F
wall = $40

; level customization
powerup = $53
barrier = $54
; enemy shots (src/eshot.asm, drawn in main.asm): 9 positions, big and small ball
ESHOT_BIG   = $AB
ESHOT_SMALL = ESHOT_BIG + 9
ESHOT_FIRST = ESHOT_BIG
ESHOT_END   = ESHOT_BIG + 18
; Tetron's lasers (resources/laser_chars.bin): 8 directions x 2x2 chars
LASER_FIRST = ESHOT_END
LASER_END   = LASER_FIRST + 32
; checkpoint (resources/checkpoint_chars.bin): post and floating C, 2x2 chars each
CHECK_POST  = LASER_END
CHECK_ICON  = CHECK_POST + 4
CHECK_END   = CHECK_POST + 8
; jetpack dots (flame.asm, drawn in main.asm): 16 positions
FLAME_FIRST = CHECK_END
FLAME_END   = FLAME_FIRST + 16
; map bonus (resources/map_chars.bin): the map to take, marks of generator and boss
MAP_CHARS   = FLAME_END
map_item    = MAP_CHARS
mark_generator = MAP_CHARS + 1
mark_boss   = MAP_CHARS + 2
gate        = MAP_CHARS + 3   ; wall on the exit, opened by the enemy with bit 6 of STRETCHED
door = $AA                   ; opened by the boss of the level
heart = $A9                  ; after the map chars (main.asm)
obj_checkpoint = $FE         ; not a char: ROW and COLUMN of the post (checkpoint.asm)
obj_tetron = $FF             ; objects table: not a char, the boss (tetron.asm)

; generator sparks (lightning bolt, normal and mirrored)
char_spark_1 = $97
char_spark_2 = $98

border_color = $00




