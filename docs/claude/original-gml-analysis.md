# Analisi del sorgente originale (Game Maker) — Hero v6 (9 marzo 2025)

Materiale Remar in `resources/original/`:
- `source/hero.gmd` — Game Maker 5.3A (non cifrato: il GML si legge direttamente)
- `source/hero.gmk` — Game Maker 7.0 (stesso gioco)
- `source/hero_gmd_extracted.txt` — tutte le stringhe del `.gmd` (nomi risorse e codice GML) in
  ordine, con offset esadecimale (stringhe con prefisso di lunghezza int32).
- `source/manual.txt`, `source/LEGAL.txt` — manuale e licenza
- `music/*.xm` — musiche originali (XM, dalla v5), utili come riferimento per le versioni SID
- `sound/*.wav` — effetti sonori originali di Remar (dalla v5; prima erano presi da NES Life Force)
- `hero/*.bmp` + `README_remar.txt` — sprite dump ufficiale

**Licenza** (`LEGAL.txt`): uso, modifica e condivisione libere e gratuite; mod e giochi freeware
permessi senza chiedere; **niente vendita**, niente siti con pubblicità; **crediti obbligatori**:
"Game design, script, code, graphics, SFX, music: Daniel Remar".

## Tempi

La v6 gira a **40 passi/s** (la v4 e precedenti a 34). Il C64 PAL fa 50 frame/s:
- velocità: px/passo GM × **0,8** = px/frame C64
- tempi: passi GM × **1,25** = frame C64

Ogni nemico ha un contatore `tim` che sostituisce le vecchie timeline.

## Struttura comune dei nemici mobili (`scr_<tipo>step`)

1. `tim` 0, 10, 20 (30): lampeggio di comparsa (`image_single` 1/0/1/0).
2. Reaver e hunter mirano già a `tim==30`.
3. `tim==40`: `speed = velocità del tipo`, `scr_home()` (mira), parte.
4. A `tim==N` (per tipo): `tim=40`, ri-mira, rimette la velocità piena e, se il nemico si
   sovrappone a un altro dello stesso tipo con id maggiore, **randomizza** velocità e direzione
   (anti-ammucchiamento). L'hunter spara anche un colpo mirato.
5. `scr_home`: `direction = point_direction(nemico, eroe)` → **angolo libero**, non 4 direzioni.
6. Muri: `action_bounce` (inverte la componente che collide con un solido).
7. Bordi stanza (`scr_enemymove(w,h)`): se entro `w` px da un bordo, forza `hspeed`/`vspeed`
   verso l'interno (`abs`), margine 8 px (10 per l'hunter). Stanza GM = 320×320.
8. Reaver e hunter si girano verso la direzione di moto (`direction` in (90,270] → sinistra).

## Valori — difficoltà Normal/Original (Easy tra parentesi)

| Nemico | Vel. GM | px/frame C64 | Ri-mira ogni (passi) | frame C64 | HP | Anti-ammucchiamento | Extra |
|---|---|---|---|---|---|---|---|
| drone | 1,0 (0,75) | 0,80 | 80 (120) | 100 | 2 (1) | vel ×0,25–1, dir ±10° | — |
| reaver | 2,0 (1,5) | 1,60 | 20 (30) | 25 | 4 (2) | vel ×0,5–1, dir ±5° | si gira |
| crusher | 2,2 (1,6) | 1,76 | 56 (84) | 70 | 8 (4) | vel ×0,5–1, dir ±5° | — |
| hunter | 1,8 (1,3) | 1,44 | 68 (102) | 85 | 16 (8) | vel ×0,5–1, dir ±5° | colpo mirato a ogni ri-mira, vel. 3,0 (2,2) → 2,4 px/f; si gira |
| spawner | fermo | — | — | — | 16 (8) | — | ogni 40 (60) passi = 50 frame: colpo in direzione casuale 0–180°, vel. 1,7 (1,2); ogni 120 (180) passi = 150 frame: genera drone o reaver (50/50) se ci sono meno di 3 drone **e** meno di 3 reaver |
| generator | fermo | — | — | — | 32 (16) | — | ogni 80 (120) passi = 100 frame: 4 volte su 5 un colpo casuale nel cono di 90° davanti (vel. 1,9) + un colpo mirato (1,7); la 5ª volta ventaglio di 9 colpi a 11,25° (1,7). Alla morte toglie le barriere |
| annihilator | 2,0 (1,5) | 1,60 | — | — | 64 (32) | — | boss, mine e raggi |
| tetron | 2,0 (1,5) | — | — | — | 128 (64) | — | boss finale |

Eroe: 2,0 px/passo (1,6 px/frame C64), diagonale 1,42 (1,14), colpo 4,0 (3,2), supercolpo 3,0.
Max 5 colpi a schermo (9 con supergun).

Note:
- Gli oggetti `obj_*_s` sono **segnaposto** nella stanza: all'ingresso creano il nemico vero.
  Corrisponde alla nostra lista nemici per stanza.
- Un nemico `boss` (hunter/spawner/annihilator) alla morte apre la porta della stanza.
- Livelli: L1 3×3 stanze, L2 4×4, L3 5×5, L4 6×6, L5 8×8, L6 4×1, LX 3×3.
- Dalla v5 ci sono i checkpoint (cambiano il punto di rinascita; toccati di nuovo mostrano
  l'automappa) e la collisione eroe/nemico è un po' più tollerante.

## Conseguenze per il port C64

- **Movimento vettoriale a sub-pixel** al posto dell'inseguimento a 4 direzioni: `vx, vy` in
  virgola fissa 8.8 per nemico, posizione con parte frazionaria.
- **Mira**: da `dx, dy` (eroe − nemico) un angolo quantizzato (es. 32 direzioni) con ottante +
  tabella `atan`, poi `vx, vy` da tabelle seno/coseno scalate per la velocità del tipo.
- **Rimbalzo**: con `char_attr`: se il passo in X tocca un solido si inverte `vx`, se lo tocca
  in Y si inverte `vy` (assi controllati separatamente).
- **Ciclo per tipo come dati** nelle tabelle `kind_*`: velocità, frame di ri-mira, comparsa,
  sparo, randomizzazione anti-ammucchiamento, HP per difficoltà.
- Il flow field (BFS) proposto all'inizio **non serve**.
