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
| `tools/perf/` | misura del tempo per frame in linee raster (VICE) |

Memoria: musica SID `$1000`, sprite `$2000` (puntatore sprite = `$80 + n`), charset `$2800`,
livelli compressi `$3000`–`$7FFF` (`LEVELS`), codice `$8000`–`$BFFF` (la ROM del BASIC è spenta
all'avvio, `$01=$36`: il gioco usa solo il KERNAL), mappa F1 a `$C000` (copia dello schermo),
`$C400` (tabelle conteggio muri, generate all'avvio), `$C600` (variabili, `visited`).

**Livelli**: tutti compressi in memoria insieme, elencati in `level_table` (`main.asm`); il
corrente è `current_level` e `.f_load_level` copia la sua intestazione in `level_w`, `level_h`,
`level_enemies`, `level_rooms`. Livello e stanza di partenza: `current_level` e `current_room` in `variables.asm`.
Blocco livello (`src/levels/level_N.asm`): `+0` larghezza in stanze, `+1` altezza, `+2/+3`
tabella nemici, `+4` stanze compresse a **1 bit per cella** (1 = muro, 0 = vuoto, bit 7 per
primo), 125 byte a stanza, **riga per riga, da sinistra a destra**; poi i nemici (stanza, numero,
voci SPRITE X Y MSB STRETCHED; stanze in ordine crescente, `$FF` in fondo).
Stanza n (da 1) = `level_rooms + (n-1)*125`, decompressa direttamente sullo schermo al cambio
stanza (`.f_draw_room`); destra/sinistra ±1, su/giù ±larghezza.
Flusso: **sorgente** = un progetto CharPad per livello, tutti con lo stesso charset, con la
**mappa disegnata a griglia** di stanze (livello 1: `level_1.ctm`, 120×75 = 3×3).
`python3 tools/levels/pack_all.py` legge i `.ctm` (elenco `LEVELS` nello script), taglia la
griglia in stanze, le mette in fila riga per riga e scrive `resources/levels/NAME.compressed.bin`
= larghezza, altezza, stanze compresse (anche questi in git, così la build VS64 non ha passi in
più). Niente export a mano. Vuoto `$3F` (quello del charset con le lettere), muro `$40`; lo
script si ferma se trova altri caratteri: barriere, power-up ecc. sono oggetti messi dal motore.
In memoria i livelli stanno uno dopo l'altro come un unico file; la posizione dei nemici
nell'intestazione è relativa all'inizio del livello.
Livelli 2–5 (`level_2..5.ctm`, 4×4, 5×5, 6×6, 8×8 stanze come le dimensioni dell'originale):
**segnaposto** con stanze originali generate da `tools/levels/make_placeholder_ctm.py NAME W H`
(bordo, porte che combaciano, corridoio a croce), senza nemici: vanno ridisegnati in CharPad.
Memoria: i 5 livelli compressi occupano circa 18,8 KB dei 20 KB a `$3000`–`$7FFF`; per altri
livelli servirà un altro buco o un'altra compressione. Un solo `Hero.prg` con tutti i livelli: per
provarne uno si cambia `current_level` (e `current_room`) in `variables.asm`. Le stanze dell'originale sono
quadrate (20×20 blocchi da 16 px): vanno ridisegnate a mano per il 40×25 del C64.

Livello 1: sorgente `level_1.ctm` (mappa convertita da colonna 40×225 a griglia
120×75). Non più usati: `resources/hero_levels_uncompressed.bin`,
`resources/hero_levels_compressed.bin`, `resources/compress.py`.
Sorgenti CharPad in `resources/src/Charset & Map`.

**Charset unico** (153 caratteri): il gioco usa solo `resources/hero_charset.bin`, sia per il
titolo sia per le stanze. Lo contengono, identico, i due progetti CharPad attuali
`level_1.ctm` (livello) e `title.ctm` (titolo): se si ritocca un carattere va fatto
in entrambi, poi si riesporta `hero_charset.bin`. Flusso: il `.ctm` è il sorgente, da lì si
esportano a parte charset e mappe. Gli altri `.ctm` e `char.bin`/`chars.bin` sono vecchi.
Caratteri aggiunti da Claude: `$97`/`$98` fulmine (normale/specchiato), scintille del generator.

## Nemici (`src/enemy.asm`)

- Slot 0..5 → sprite hardware 2..7. Ogni slot ha una riga di 5 byte in `enemies`
  (SPRITE, X, Y, MSB, HITS — formato condiviso con `bullet.asm`) più, indicizzati per slot,
  `enemy_kind`, `enemy_timer` (frame dalla comparsa), `enemy_angle` (0..63), posizione
  sub-pixel `en_xf/en_yf` e velocità 8.8 `en_vxl/vxh`, `en_vyl/vyh`.
- **Modello dell'originale** (`docs/claude/original-gml-analysis.md`): 50 frame di comparsa
  (sprite "inattivo": drone occhio chiuso, reaver frontale; al frame 39 sprite attivo
  girato verso l'eroe), poi mira all'eroe con angolo libero (64 direzioni: ottante + `atan_tab`),
  moto rettilineo, rimbalzo su muri e bordi, ri-mira ogni `kind_reaim` frame; se si
  sovrappone a uno dello stesso tipo varia direzione e velocità (anti-ammucchiamento).
- Tabelle per tipo in fondo a `enemy.asm`: sprite, HP (`kind_hits`), `SPEED_xxx` in px/frame
  (le tabelle `vel_lo/vel_hi` sono generate da ACME), `kind_reaim`, comportamento
  (`BEH_STATIC` / `BEH_HOMING` / `BEH_PULSE`), riquadro di collisione (`kind_box_*`).
- **Generator** (`BEH_PULSE`): alterna sprite normale e ingrandito 2× (`$D017`/`$D01D`) ogni
  `GEN_PULSE_FRAMES`; da piccolo è spostato per restare centrato e ha intorno fulmini
  (`spark_dr`/`spark_dc`, nessuno a destra: da lì sparerà). La posizione base in `enemies`
  non cambia, la collisione dei proiettili usa `.f_enemy_base_row_column`.
- **Budget per frame**: al massimo un nemico mira per frame (`aim_token`); i muri si
  controllano solo quando il bordo del riquadro entra in una nuova cella; solidità da
  `char_attr`. Misurato: `.f_move_enemies` ≤ ~47 linee raster con 3 nemici (prima 103–110).
  Strumenti in `tools/perf/`.
- Da fare: colpo mirato dell'hunter, spawner (spara e genera nemici), generator che spara,
  difficoltà Easy.

## Mappa (F1, `src/map.asm`)

Ogni stanza visitata diventa 5×3 caratteri a quarti di blocco (10×6 "pixel"; pixel acceso con
almeno 4 muri, cioè una linea intera; i pixel del bordo seguono solo la riga/colonna di bordo,
con almeno 3 muri su 4-5 celle, così si vedono le porte). Gioco in pausa; apertura e chiusura salvano/ripristinano
lo schermo in 3 + 2 frame, poi una stanza per frame (~150 linee raster), così la musica non salta.
F1 si legge solo a joystick fermo.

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
(in `variables.asm`) impostato alla stanza voluta (`tools/perf/bench.py` lo fa da solo).
Partenza normale: livello 1, stanza 8 (`current_level` `$01`, `current_room` `$08`); se si
cambiano per una prova, rimetterli prima del commit. All'avvio la stanza di partenza mostra
"LEVEL n" per 3 secondi (`.f_level_text_*` in `title.asm`, posizione `LEVEL_TEXT_ROW/COL`).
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

1. Formato di livello generico: fatto il blocco con intestazione, griglia X×Y e nemici come
   dati, tutti i livelli compressi in memoria, decompressa solo la stanza corrente. Mancano gli
   oggetti per stanza come dati (sostituire `.f_customize_room_level_1`), stanza e posizione di
   partenza nell'intestazione, il passaggio al livello successivo.
2. ~~Movimento nemici come nell'originale~~ (fatto). Mancano i proiettili nemici: colpo
   mirato dell'hunter, generator.
3. Spawner/summoner: ogni 50 frame spara in direzione casuale, ogni 150 frame genera un drone
   o un reaver negli slot liberi (max 3 per tipo). Valori da v6, difficoltà Normal.
4. Eroe e proiettili su `char_attr`; collisione eroe/nemico (`.f_check_hero_enemy_collision`).

## Problemi noti

- Se uno slot generator viene saltato (generator già distrutto) e non è l'ultimo della stanza,
  i nemici negli slot successivi non si muovono (il ciclo si ferma al primo slot vuoto).
- `.f_check_hero_enemy_collision`: controlla il bit 0 (sprite 0) ma il commento dice sprite 1;
  scrivere su `$D01E` è inutile (si azzera in lettura); alla collisione non fa ancora nulla.
