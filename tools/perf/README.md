# Misura del tempo per frame (linee raster)

Strumenti per misurare quante linee raster usano le routine del game loop, senza toccare i
sorgenti: ogni script copia `src/` e `resources/` accanto al file di output, salta il titolo,
parte nella stanza indicata e assembla una versione strumentata.

- `prof.py <repo> <stanza> <out.prg>` — massimo di linee per routine, salvato in memoria:
  `$02A7` `.f_move_enemies`, `$02A8` `.f_enemy_aim`, `$02A9` `.f_enemy_box_blocked`,
  `$02AA` `.f_move_hero`, `$02AB` `.f_move_bullets`, `$02AC` `.f_check_hero_bullets_collision`.
  Le routine vengono chiamate tramite trampolini, quindi il codice misurato non si sposta.
- `bench.py <repo> <stanza> <out.prg>` — solo `.f_move_enemies` (in `$02A7` e a schermo in alto a destra).
- `measure.sh <prg> <porta>` — avvia VICE in warp con il monitor remoto, dopo 12 s legge
  `$02A7-$02AC` e chiude.

Esempio (usare una cartella temporanea per l'output):

```sh
python3 tools/perf/prof.py . 04 /tmp/perf/prof_04.prg
tools/perf/measure.sh /tmp/perf/prof_04.prg 6510
```

I valori sono in esadecimale (linee raster, ~63 cicli l'una meno badline e DMA degli sprite).
