# Hero C64 — note di progetto

Port per Commodore 64 di **Hero** di Remar Games (2004), in assembly 6502 (assembler **ACME**).
Riferimento gameplay: https://www.youtube.com/watch?v=ecuyR233yVg
L'utente scrive in italiano: rispondere in italiano.

## Obiettivo: motore generico

- Il motore **non deve essere legato a un livello o a una stanza specifica**: i livelli saranno
  blocchi di dati caricati in memoria (mappa + nemici + oggetti per stanza).
- Mai codici carattere, numeri di stanza o dati del livello 1 scritti nel codice del motore:
  comportamenti per tipo di nemico e per carattere vanno in **tabelle**.
- I nemici devono muoversi con "naturalezza" nel labirinto cercando di insidiare l'eroe,
  ognuno con il proprio pattern.

## Struttura

| File | Contenuto |
|---|---|
| `src/main.asm` | entry point, layout memoria, IRQ raster e game loop (`.f_game_irq`), disegno stanza |
| `src/enemy.asm` | setup nemici della stanza, movimento, **tabelle dei tipi di nemico** |
| `src/bullet.asm` | proiettili dell'eroe e collisioni con i nemici |
| `src/hero.asm` | movimento eroe, collisione eroe/nemico (in lavorazione) |
| `src/common.asm` | utility: riga/colonna di uno sprite, `get_char`/`put_char`, joystick |
| `src/const.asm` | costanti: sprite, caratteri, `DIR_xxx`, `ATTR_xxx` |
| `src/variables.asm` | variabili, nemici del livello 1, tabelle schermo, `char_attr` |
| `src/sprite.asm`, `src/maze.asm` | vecchi file **non inclusi** nella build |
| `resources/original/` | grafica originale di Hero (Remar) |
| `docs/claude/` | note di lavoro di Claude |

Memoria: musica SID `$1000`, sprite `$2000` (puntatore sprite = `$80 + n`), charset `$2800`,
livello `$5000` (9 stanze da 1000 byte, griglia 3×3), codice `$8000`.

Dati del livello in uso: `resources/hero_levels_uncompressed.bin` = `level_1_remapped.bin`
con il carattere vuoto `$10` → `$3F`. `level_1.bin` è la versione con il charset vecchio.
`hero_levels_compressed.bin` (1 bit per cella, da `resources/compress.py`) non è ancora usato.
Sorgenti CharPad in `resources/src/Charset & Map`.

## Nemici (`src/enemy.asm`)

- Slot 0..5 → sprite hardware 2..7. Ogni slot ha una riga di 5 byte in `enemies`
  (SPRITE, X, Y, MSB, HITS — formato condiviso con `bullet.asm`) più `enemy_kind`,
  `enemy_dir`, `enemy_timer` indicizzati per slot.
- Ogni tipo (drone, reaver, crusher, hunter, generator, summoner) è una colonna nelle tabelle
  in fondo a `enemy.asm`: sprite inattivo/sinistra/destra, punti vita, velocità
  (frame di attesa tra due passi), comportamento, riquadro di collisione (`kind_box_*`).
- Comportamenti (`BEH_xxx`): `STATIC`, `CHASE` (insegue diretto), `HUNT` (asse più lontano,
  se bloccato prova l'altro e scivola), `PATROL_H`, `PATROL_V` (rimbalzano sui muri).
  Dispatch con il trucco RTS (tabelle `behaviour_lo/hi` con indirizzo - 1).
- Muri: `.f_enemy_check_wall` calcola il riquadro **dopo** il passo (X a 9 bit) e controlla
  il lato di avanzamento. Solidità letta da `char_attr` (`ATTR_SOLID_ENEMY`), mai da `#wall`.

## Attributi dei caratteri

`char_attr` (256 byte in `variables.asm`): flag `ATTR_SOLID_ENEMY`, `ATTR_SOLID_HERO`,
`ATTR_SOLID_SHOT`, `ATTR_DEADLY`. Per ora generata in assemblaggio (`wall` e `barrier` solidi);
in futuro arriverà con livello/charset (CharPad esporta un byte di attributi per carattere).
Eroe e proiettili non la usano ancora.

## Build

L'utente compila con l'estensione VS64 di VS Code (`build/build.ninja`, `ninja` non installato).
Attenzione: a volte si prova un `build/Hero.prg` vecchio. Build manuale equivalente, **da
lanciare dentro `build/`** (così `../resources` si risolve):

```sh
cd build && acme --msvc --maxerrors 99 -DDEBUG=1 -f cbm --cpu 6510 \
  -I .. -I . -r Hero.report -o Hero.prg ../src/main.asm
```

## Test senza interazione (VICE)

```sh
x64sc -default -silent -sounddev dummy -warp -autostartprgmode 1 \
  -autostart Hero.prg -limitcycles 15000000 -exitscreenshot shot.png
```

Exit code 1 è normale. Per provare una stanza: compilare una copia con `current_room`
(in `variables.asm`, default `$08`, stanza senza nemici) impostato alla stanza voluta.
Stanze con nemici nel livello 1: 1 (generator), 2 (reaver, hunter), 3 (drone, summoner),
4 (2 drone, reaver), 5 (drone, crusher), 7 (3 drone), 9 (2 drone, reaver).

## Materiale originale

Gioco originale **v6 (9 marzo 2025)** da `~/C64/hero` (la cartella `~/C64/Hero` è la vecchia v4):
sorgenti Game Maker in `resources/original/source/` (`hero.gmd` GM 5.3A leggibile, `hero.gmk`
GM 7, `LEGAL.txt`, `manual.txt`, `hero_gmd_extracted.txt` con tutto il GML estratto), musiche
XM in `resources/original/music/`, effetti in `resources/original/sound/`.
Analisi del comportamento originale (velocità, cicli, HP dei nemici) in
`docs/claude/original-gml-analysis.md`. **Crediti obbligatori**: "Game design, script, code,
graphics, SFX, music: Daniel Remar".

Sprite dump ufficiale Remar copiato in `resources/original/hero/` (84 bmp: mappe
`spr_map_level1..6` e `levelx` — minimappa in 3 frame affiancati —, sprite di eroe e nemici,
blocchi, intro, testi). Licenza in `resources/original/README_remar.txt`, da tenere sempre
insieme agli sprite: si possono vedere, modificare e condividere gratis; **vietato venderli**
o ospitarli su siti con pubblicità.

## Note di lavoro di Claude

Note, analisi e appunti di Claude che non stanno in questo file vanno in `docs/claude/`
(dentro il repo, così si riprendono da qualsiasi PC). Non usare la memoria locale della macchina.

## Roadmap

1. Formato di livello generico + loader (intestazione, mappe anche compresse, nemici e oggetti
   per stanza come dati; sostituisce `LEVEL_1_*`, `enemies_level_1`,
   `.f_customize_room_level_1` e la griglia 3×3 fissa).
2. Movimento nemici come nell'originale (vedi `docs/claude/original-gml-analysis.md`):
   mira all'eroe con angolo libero, moto rettilineo a velocità sub-pixel (8.8), rimbalzo su
   muri e bordi, ri-mira periodica per tipo; l'hunter spara a ogni ri-mira.
3. Spawner/summoner: ogni 50 frame spara in direzione casuale, ogni 150 frame genera un drone
   o un reaver negli slot liberi (max 3 per tipo). Valori da v6, difficoltà Normal.
4. Eroe e proiettili su `char_attr`; collisione eroe/nemico (`.f_check_hero_enemy_collision`).

## Problemi noti

- Se uno slot generator viene saltato (generator già distrutto) e non è l'ultimo della stanza,
  i nemici negli slot successivi non si muovono (il ciclo si ferma al primo slot vuoto).
- `.f_check_hero_enemy_collision`: controlla il bit 0 (sprite 0) ma il commento dice sprite 1;
  scrivere su `$D01E` è inutile (si azzera in lettura); alla collisione non fa ancora nulla.
