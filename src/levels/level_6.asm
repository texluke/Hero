; Level 6 (format: see level_1.asm): CharPad project level_6.ctm
; (map = grid of 4x1 rooms), packed by tools/levels/pack_all.py.
; Rooms and enemies from the original game, converted by
; tools/levels/make_from_original.py.
    !bin "../resources/levels/level_6.compressed.bin", 2         ; width, height (from CharPad)
    !word level_6_enemies - level_6   ; relative to the level start
    !byte 1                 ; start room
    !byte <120, >120, 170   ; start position of the hero: X, MSB, Y
    !word level_6_objects - level_6
    !bin "../resources/levels/level_6.compressed.bin", , 2       ; rooms

level_6_enemies
    ;       SPRITE                X       Y       MSB      STRETCHED
    !byte $FF               ; end of table

level_6_objects
    ;       ROOM   CHAR            ROW  COLUMN  HEIGHT
    !byte   3,     heart,          14,  19,     1
    !byte   4,     obj_tetron,     8,   27,     1
    !byte $FF               ; end of table
