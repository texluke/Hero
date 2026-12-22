; HUD sprites: energy (1, 2, 3 bars)
ptr_energy_1 = HUD_SPRITES_AT / 64
ptr_energy_2 = ptr_energy_1 + 1
ptr_energy_3 = ptr_energy_1 + 2
!for n, 1, 3 {
    !fill 6, 0
    !for r, 2, 18 {
        !for b, 1, 3 {
            !if b <= n { !byte %11111100 } else { !byte 0 }
        }
    }
    !fill 7, 0
}
