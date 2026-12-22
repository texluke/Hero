; HUD sprites, free slots $14..$16 of sprites.bin: energy (1, 2, 3 bars)
!for n, 1, 3 {
    !fill 6, 0
    !for r, 2, 18 {
        !for b, 1, 3 {
            !if b <= n { !byte %11111100 } else { !byte 0 }
        }
    }
    !fill 7, 0
}
