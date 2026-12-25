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
| `src/info.asm` | istruzioni: tasto I nel titolo, 2 pagine (come si gioca, nemici con i colpi da `kind_hits`) |
| `src/eshot.asm` | colpi dei nemici: chi spara e come (`kind_fire_xx`), movimento, danno |
| `src/bullet.asm` | proiettili dell'eroe e collisioni con i nemici |
| `src/hero.asm` | movimento eroe, collisione eroe/nemico (in lavorazione) |
| `src/common.asm` | utility: riga/colonna di uno sprite, `get_char`/`put_char`, joystick |
| `src/mux.asm` | multiplexer: 7 nemici (sprite virtuali `vs_xxx`) sugli sprite hardware 2–7 |
| `src/tetron.asm` | Tetron, il boss finale: 2×3 sprite, pose, movimento, laser, colpi subiti, morte |
| `src/checkpoint.asm` | checkpoint: disegno, tocco, punto di rinascita |
| `src/flame.asm` | puntini del jetpack |
| `src/cheats.asm` | trucchi scritti durante il gioco, pagine finali (bonus, elenco dei trucchi) |
| `src/ending.asm` | testo del finale (sta dopo i livelli, mostrato da `.f_show_ending` di `info.asm`) |
| `src/hud.asm` | energia e vite nel bordo basso (sprite 3–7 riusati), urti, morte, nuova partita |
| `src/hud_sprites.asm` | sprite dell'energia, messi negli slot liberi `$14`–`$16` |
| `src/const.asm` | costanti: sprite, caratteri, `DIR_xxx`, `ATTR_xxx` |
| `src/variables.asm` | variabili, nemici del livello 1, tabelle schermo, `char_attr` |
| `src/sprite.asm`, `src/maze.asm` | vecchi file **non inclusi** nella build |
| `resources/original/` | grafica originale di Hero (Remar) |
| `src/level_keys.asm` | tasti di debug: F3 livello indietro, F5 avanti, F7 ricarica (`LEVEL_KEYS = 0` li toglie) |
| `docs/claude/` | note di lavoro di Claude; **per riprendere: `stato-lavori.md`** |
| `tools/perf/` | misura del tempo per frame in linee raster (VICE) |
| `tools/bot/` | giocatore automatico in VICE: attraversa i livelli senza toccare il codice (`README.md`) |

**Sprite**: il sorgente è il progetto SpritePad `resources/src/Sprite/hero.spd` (`$00`–`$1F` gioco, `$20`–`$37`
Tetron). Dopo ogni modifica: `python3 tools/sprites/pack_sprites.py`, che scrive `sprites.bin` e `tetron.bin`.
`make_bosses.py --force` ridisegna boss e generator dall'originale **sopra** i ritocchi fatti in SpritePad.

Memoria: Tetron `$0840`–`$0E3F` (24 sprite), musica SID `$1000`, sprite `$2000` (puntatore sprite = `$80 + n`), charset `$2800`,
livelli compressi `$3000`–`$5FFF` (`LEVELS`), codice `$6000`–`$BFFF` (`CODE`) (la ROM del BASIC è spenta
all'avvio, `$01=$36`: il gioco usa solo il KERNAL), mappa F1 a `$C000` (copia dello schermo),
`$C400` (tabelle conteggio muri, generate all'avvio), `$C600` (variabili, `visited`), `$C700` (velocità dei colpi), `$CD00`–`$CD81` (stanza scompattata, `ROOM_BUF`).

**Livelli**: tutti compressi in memoria insieme, elencati in `level_table` (`main.asm`); il
corrente è `current_level` e `.f_load_level` copia la sua intestazione in `level_w`, `level_h`,
`level_enemies`, `level_start` (stanza e posizione dell'eroe), `level_rooms`. Livello di partenza:
`current_level` in `variables.asm`; `start_room` = `$00` usa la stanza dell'intestazione, un
altro valore forza la stanza (solo per prove).
Blocco livello (`src/levels/level_N.asm`): `+0` larghezza in stanze, `+1` altezza, `+2/+3`
tabella nemici, `+4` stanza di partenza, `+5` X, `+6` MSB, `+7` Y dell'eroe, `+8/+9` tabella oggetti, `+10` lunghezza di ogni stanza compressa (1 byte), poi le stanze
**riga per riga, da sinistra a destra**; poi i nemici (stanza, numero,
voci SPRITE X Y MSB STRETCHED; stanze in ordine crescente, `$FF` in fondo) e gli **oggetti**
(voci STANZA CARATTERE RIGA COLONNA ALTEZZA, `$FF` in fondo): `.f_place_objects` li mette sullo
schermo dopo i muri; `powerup` salta se già preso, `barrier` se il generator è distrutto, `door` se il boss è morto.
**Boss, porte, uscite**: il boss del livello ha il bit 7 di STRETCHED nella tabella nemici (primo della sua
stanza); quando muore `doors_open` = 1, le porte spariscono e non torna più fino a un nuovo livello. **Uscita** =
qualsiasi varco nel bordo esterno del livello: attraversarlo chiama `.f_next_level` (`hero.asm`). Dopo il
6 si torna all'1 (il 6 non ha uscite: finisce con la morte del Tetron). Verificato: tutti i livelli si completano.
**Stanza compressa**: 125 byte a 1 bit per cella (1 = muro, bit 7 per primo), 5 per riga; si salvano 16 byte di flag
(1 = diverso dal byte sopra; sopra la prima riga ci sono muri) e solo i byte diversi. `.f_room_ptr` (A = stanza) la
scompatta in `ROOM_BUF`, per disegno e mappa F1: al massimo 119 linee raster. Al cambio stanza la disegna `.f_draw_room`; destra/sinistra ±1, su/giù ±larghezza.
Flusso: **sorgente** = un progetto CharPad per livello, tutti con lo stesso charset, con la
**mappa disegnata a griglia** di stanze (livello 1: `level_1.ctm`, 120×75 = 3×3).
`python3 tools/levels/pack_all.py` legge i `.ctm` (elenco `LEVELS` nello script), taglia la
griglia in stanze, le mette in fila riga per riga e scrive `resources/levels/NAME.compressed.bin`
= larghezza, altezza, stanze compresse (anche questi in git, così la build VS64 non ha passi in
più). Niente export a mano. Vuoto `$3F` (quello del charset con le lettere), muro `$40`; lo
script si ferma se trova altri caratteri: barriere, power-up ecc. sono oggetti messi dal motore.
In memoria i livelli stanno uno dopo l'altro come un unico file; la posizione dei nemici
nell'intestazione è relativa all'inizio del livello.
Livelli 1–6 (3×3, 4×4, 5×5, 6×6, 8×8, 4×1 stanze): **sono quelli originali di Remar**, muri e nemici
letti da `hero.gmd` con `tools/levels/make_from_original.py` (scrive `level_N.ctm` e
`src/levels/level_N.asm`; `--preview DIR` fa il confronto in PNG). Un blocco originale = 2 caratteri
in larghezza; 5 righe su 20 vengono ripetute e i passaggi più bassi di 3 righe scavati, perché
l'eroe del C64 è più alto. I passaggi in diagonale
troppo bassi non li vede: sono aperti a mano con la tabella `DIG` (livello 4 stanza 16, livello 5 stanze 2 e 32). Nel livello 4
l'uscita si raggiunge dalla stanza 16 anche senza uccidere il boss: è così anche nell'originale. **Con `--force` sovrascrive i ritocchi fatti in CharPad.** Le parti
mobili dell'originale non si fanno (scelta di Tex: troppo lavoro per poco), si sostituiscono in modo sensato. La stanza 49 del livello 5 ha 7 nemici invece di 9.
Memoria: livelli e testo del finale fino a `$5C62` (limite `$6000`); se non bastano si sposta `CODE`. Per provare un livello si cambia
`current_level` in `variables.asm`.

Livello 1: partenza dell'eroe e posizione del generator sono scelte a mano (`HERO`, `GENERATOR` nello
script). La mappa disegnata da Tex è in git (commit `ff7dee3`). Non più usati: `resources/hero_levels_uncompressed.bin`,
`resources/hero_levels_compressed.bin`, `resources/compress.py`.
Sorgenti CharPad in `resources/src/Charset & Map`.

**Charset unico** (153 caratteri): il gioco usa solo `resources/hero_charset.bin`, sia per il
titolo sia per le stanze. Lo contengono, identico, i due progetti CharPad attuali
`level_1.ctm` (livello) e `title.ctm` (titolo): se si ritocca un carattere va fatto
in entrambi, poi si riesporta `hero_charset.bin`. Flusso: il `.ctm` è il sorgente, da lì si
esportano a parte charset e mappe. Gli altri `.ctm` e `char.bin`/`chars.bin` sono vecchi.
Caratteri aggiunti da Claude: `$97`/`$98` fulmine (normale/specchiato), scintille del generator.

## Nemici (`src/enemy.asm`)

- Slot 0..6 → sprite virtuali di `src/mux.asm` (il codice dei nemici non scrive mai nel VIC). Ogni slot ha una riga di 5 byte in `enemies`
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
- **Generator** (`BEH_PULSE`): sempre ingrandito 2×, alterna ogni `GEN_PICTURE_FRAMES` i due disegni
  dell'originale (sfera grande con cratere, sfera piccola con due riflessi): sprite `$12` e `$1C`
  (`generator_2`). Intorno, fulmini a caso negli
  8 punti `spark_dr`/`spark_dc` (solo celle vuote; liberi i lati a metà altezza: da lì sparerà).
  La collisione dei proiettili usa `.f_enemy_base_row_column` e, riga per riga, `gen_first`/`gen_after`. (Prima un salto a
  un'etichetta anonima `+` usciva dalla routine: attenzione, ACME la cerca anche oltre la fine della routine e del file.)
- **Colpi dei nemici** (`src/eshot.asm`): caratteri, non sprite. Pallino 4×4 in 9 posizioni dentro la cella (passi di
  2 pixel, caratteri `$AB`–`$BC`), massimo `MAX_ESHOTS` = 16, angolo libero, unità di 2 pixel. Passano sotto a scritte,
  scintille e cuori, si fermano sui muri; colpito l'eroe (`eshot_hit`) il danno lo dà `.f_check_hero_enemy_collision`.
  Per far sparare un tipo: `kind_fire_every` + una routine in `kind_fire_lo/hi`. Generator: un colpo a caso + uno
  mirato ogni 100 frame, la quinta volta ventaglio di 9. Hunter: un colpo mirato ogni 85 frame. Annihilator: ciclo di 150
  frame (`ANNI_xxx`): croce di 4 + mina, si ferma e mira, raffica di 3 + mina, riparte verso l'eroe o a caso. Le mine
  usano al massimo `MAX_MINES` posti. Velocità (`ESPEED_xxx`) = valori originali senza ×0,8, perché il nostro eroe è più
  veloce del 25%; tabelle generate all'avvio in `$C700`–`$CA7F` (128 byte per velocità), variabili dei colpi (`ES_VARS`) da `$CA80`. Misurato: circa 5 linee raster a colpo, 79 con 16.
- **Budget per frame**: al massimo un nemico mira per frame (`aim_token`); i muri si
  controllano solo quando il bordo del riquadro entra in una nuova cella; solidità da
  `char_attr`. Misurato: `.f_move_enemies` ≤ ~47 linee raster con 3 nemici (prima 103–110).
  Strumenti in `tools/perf/`.
- **Annihilator** (mini-boss, livelli 3–5): uno sprite ingrandito
  (slot `$14`–`$17`; le barre dell'HUD sono a `$0E40`), 64 colpi; si muove e spara con `.f_fire_annihilator`
  (`eshot.asm`).
- La posizione dei nemici in `hero.gmd` è il **centro** dello sprite.
- **Summoner** (`.f_fire_summoner`, `.f_summon`): un colpo verso l'alto ogni 50 frame e ogni 150 un drone o un reaver
  sulle sue corna, se in stanza ce ne sono meno di 3 per tipo. Niente memoria dinamica (scelta di Tex): i 7 posti della
  stanza sono sempre pieni, quelli senza nemico valgono `sprite_enemy_killed` (invisibili, ignorati da tutti i cicli) e
  l'evocazione ne risveglia uno; anche i posti dei morti si riusano.
- Da fare: difficoltà Easy.

## Livello X e trucchi (`src/cheats.asm`)

- **Livello X** = livello 7 (`LEVEL_X`), il bonus segreto dell'originale (`rom_levelx`), fuori dalla sequenza: dopo il 6
  (`LEVEL_LAST`) c'è il finale. Si apre battendo il Tetron (`bonus_open`: tasto X nel titolo, fino allo spegnimento) o con `RGXTRA`.
- **Secondo boss**: bit 6 di STRETCHED = la sua morte apre l'uscita (`exit_open`), chiusa dal muro crepato `gate` (`$F8`,
  tabella oggetti). Sostituisce `mov_51`. Le parti che chiudevano l'eroe nella stanza del boss non ci sono.
  Nel convertitore: `GATE_BOSS`, e `KEEP` per scegliere quanti nemici di un tipo restano nelle stanze troppo piene.
- **Trucchi**: ultime 6 lettere confrontate con `cheat_codes` (routine in `cheat_do_lo/hi`), lette solo a joystick fermo.
  Sono gli 8 dell'originale più `RGXTRA`. Il titolo li spegne tutti.
- **Pausa**: tasto P (`game_paused`), si ferma tutto tranne la musica; la P finale di `RGCLIP` non mette in pausa.
- **Pagine**: finale del Tetron -> `info_text_bonus` -> titolo; uscita dal livello X -> `info_text_cheats` (elenco) -> titolo.

## Mappa (F1, `src/map.asm`)

Ogni stanza visitata diventa 5×3 caratteri a quarti di blocco (10×6 "pixel"; pixel acceso con
almeno 4 muri, cioè una linea intera; i pixel del bordo seguono solo la riga/colonna di bordo,
con almeno 3 muri su 4-5 celle, così si vedono le porte). Gioco in pausa; apertura e chiusura salvano/ripristinano
lo schermo in 3 + 2 frame, poi una stanza per frame (~150 linee raster), così la musica non salta.
F1 si legge solo a joystick fermo.
**Bonus mappa** (idea di Tex, non nell'originale): oggetto `map_item`, stanze in `MAPS` di `make_from_original.py` (livello 4
stanza 29, livello 5 stanza 55). Preso (`map_full` = 1 fino al prossimo livello), F1 mostra tutte le stanze, quelle mai viste
in grigio (`MAP_DIM`), e sopra i muri lampeggiano i simboli (`.f_mark_objects`, `.f_mark_enemies`, `.f_marks_blink`): gli oggetti
ancora presenti (`.f_object_there`, la stessa regola del disegno delle stanze; tipi in `mark_object_kind`), generator e boss.
Caratteri nuovi `$F5`–`$F7` in `resources/map_chars.bin`, disegnati in `tools/sprites/make_map_chars.py`.

## Multiplexing degli sprite (`src/mux.asm`, `src/hud.asm`)

Sprite 0 = eroe, 1 = bolla (resta lì, scelta di Tex), 2–7 = nemici. Massimo 7 nemici per stanza.
- `.f_mux_build` (fine logica) prepara la lista da mostrare, `.f_mux_show` (linea `$20`) la scrive
  nel VIC, `.f_mux_irq` riusa il primo sprite finito per il 7° nemico (il più in basso). Se sono
  troppo vicini in verticale se ne salta uno a turno per frame (sfarfallio leggero).
- HUD: `.f_hud_show`, dalla linea `$FC`, nel bordo aperto da `.f_boder_irq`: 2 sprite per l'energia
  (fino a 3 barre l'uno), 3 per le vite (casco, sprite `$05`). Nessun nemico oltre la linea `$FB`.
  Il prossimo IRQ (linea `$FF`) va programmato **prima** di disegnare l'HUD: farlo dopo a volte
  perdeva un frame intero.
- **Sprite nel bordo alto**: il VIC confronta la Y su 8 bit, quindi uno sprite con Y < 56 riparte alla riga 256 + Y e la sua
  fine si vede nel bordo aperto. L'HUD spegne i nemici, `.f_hero_hide` eroe e bolla dalla linea `$FF` alla `$20`.
- **La logica di gioco è interrompibile** (CLI in `.f_game_irq`, `logic_busy` evita il rientro):
  gli IRQ usano solo variabili proprie, la musica salva `$FB`–`$FE`, e chi modifica `$D010`/`$D015`
  dal gioco deve farlo tra SEI e CLI.
- Misurato con 7 nemici: logica finita entro la linea 198 circa; sfora solo al caricamento della
  stanza o con molti proiettili insieme (in quel caso il frame di logica dura il doppio).

## Tetron (`src/tetron.asm`)

48×63 pixel, 2×3 sprite in alta risoluzione, 4 pose. `tools/sprites/make_bosses.py` li ricava da
`spr_tetron.bmp` (raddoppio lisciato, poi altezza da 80 a 63: "schiacciato", scelta di Tex) e mette
in `hero.spd`. Sprite hardware 2–3 = fila 1 e poi fila 3 (`.f_tetron_irq`), 4–5 = fila 2; 6–7
liberi. Nella sua stanza `.f_tetron_build` sostituisce la lista dei nemici. Si mette
con la tabella oggetti (`obj_tetron`). Tempi e velocità dell'originale (`tet_event_do`).
- **Laser**: sono colpi di `eshot.asm` (`.f_laser_new`) disegnati con 2×2 caratteri (`$BD`–`$DC`, 8 direzioni, da
  `tools/sprites/make_laser.py` → `resources/laser_chars.bin`); si spostano a celle intere e colpisce solo il centro.
  Quando e come spara: `tet_fire_at` / `tet_fire_what` (angolo fisso, mirato, ventaglio di 5), una voce per evento.
- **Colpi subiti**: `.f_tetron_shot`, chiamata da `bullet.asm`; `TET_HITS` = 128, il supergun ne conta 2. Tornano pieni
  quando si ridisegna la stanza.
- **Morte**: `tet_dying` conta `TET_DYING` frame di esplosioni (eroe fermo e invulnerabile), poi `.f_show_ending`:
  testo di Remar, fuoco, titolo, si riparte dal livello 1. Manca il finale animato dell'originale (`spr_end1..3`).

## Energia e vite (`src/hud.asm`)

5 barre (`MAX_ENERGY`), 3 vite (`MAX_LIVES`). Ogni urto contro un muro toglie una barra; tenere
premuto contro il muro conta una volta sola (`hero_bumped`). A zero barre si perde una vita: energia
piena e si riparte dalla stanza iniziale del livello. Finite le vite si torna al titolo.
**Eroe**: sprite `$00` (sinistra) e `$01` (destra) ricavati da `spr_hero.bmp` con `tools/sprites/make_hero.py --force`
(12×16 pixel, il disegno di Tex con la cresta è in git, commit `f41e4b3`). **Un solo riquadro solido** `HERO_BOX_xx`
(`hero.asm`), 8×16 come nell'originale, per muri, oggetti, nemici e colpi: `.f_check_backgroud_collision` guarda solo le
celle che tocca. `HERO_BOX_Y0` deve restare dispari: con un valore pari l'eroe passa nelle fessure di 2 righe. Lo sparo parte all'altezza della canna (2 pixel sotto quando è a cavallo di due righe).
**Jetpack** (`src/flame.asm`, come `obj_flame` dell'originale): un puntino 2×2 ogni 12 pixel percorsi, fermo dove nasce,
spento dopo `FLAME_LIFE` frame: 3 in scia. Caratteri `$E5`–`$F4` (16 posizioni nella cella), solo su celle vuote.
**Contatto con un nemico** (`.f_check_hero_enemy_collision` in `hero.asm`, scelta di Tex: non uccide subito come
nell'originale): una barra, poi `HERO_SAFE` frame (1 secondo) di invulnerabilità con lampeggio. Riquadri in software
(`kind_touch_xx`), non `$D01E`; i nemici che stanno comparendo non fanno male.
**Cuori** (idea di Tex, non nell'originale): carattere `heart` (`$A9`) nella tabella oggetti, uno per stanza al massimo;
ridà tutte le barre, a energia piena resta lì, preso non torna fino al ricaricamento del livello
(`ROOM_HEART_TAKEN` in `visited`). Stanze scelte in `HEARTS` di `make_from_original.py`.

**Morte** (`.f_hero_dies`, `.f_hero_dying_step` in `hud.asm`, come `scr_death` dell'originale): la vita si toglie subito,
l'eroe diventa l'esplosione dei nemici (sprite `$18`–`$1A`), poi sparisce; la stanza continua a muoversi e dopo
`HERO_DYING` frame (1 secondo) si rinasce o si torna al titolo. Intanto niente comandi, niente F1, nessun danno.

**Checkpoint** (`obj_checkpoint` nella tabella oggetti, riga e colonna della colonnina; caratteri `$DD`–`$E4` da
`tools/sprites/make_checkpoint.py`): toccarlo riscrive `level_start` (la copia in RAM), quindi lì si rinasce fino al
prossimo checkpoint o livello; i nemici della stanza esplodono (non boss e generator) e non tornano finché è quello
attivo (`checkpoint_room`). La mappa automatica dell'originale (secondo tocco) non serve: c'è F1.

**Titolo**: `hero_title.bin` (esportato da `title.ctm`) viene compresso in `hero_title.rle` da `pack_all.py`:
dopo un ritocco al titolo va rilanciato.

## Attributi dei caratteri

`char_attr` (256 byte in `variables.asm`): flag `ATTR_SOLID_ENEMY`, `ATTR_SOLID_HERO`,
`ATTR_SOLID_SHOT`, `ATTR_DEADLY`. Per ora generata in assemblaggio (`wall` e `barrier` solidi);
in futuro arriverà con livello/charset (CharPad esporta un byte di attributi per carattere).
La usano nemici, eroe e proiettili (`.f_char_attr`).

## PAL / NTSC

`.f_detect_ntsc` (`main.asm`, all'avvio) legge l'ultima riga raster: PAL 311, NTSC 262/261 → `video_ntsc`.
Su NTSC (60 frame al secondo) `.f_end_irq` salta 1 frame ogni `NTSC_SKIP_EVERY` = 6 (`skip_frame`): niente musica
e niente logica, così gioco e musica vanno alla velocità del PAL (movimento un po' meno fluido). Misurato in VICE:
logica 5/6 dei frame, stessa stanza con 7 nemici senza più sforamenti che in PAL.

## Build

L'utente compila con l'estensione VS64 di VS Code (`build/build.ninja`, `ninja` non installato).
Attenzione: a volte si prova un `build/Hero.prg` vecchio. Build manuale equivalente, **da
lanciare dentro `build/`** (così `../resources` si risolve):

```sh
cd build && acme --msvc --maxerrors 99 -DDEBUG=1 -f cbm --cpu 6510 \
  -I .. -I . -r Hero.report -o Hero.prg ../src/main.asm
```

**Build pubblica**: `tools/make_release.sh` scrive `release/hero-beta.prg` (in git, con `release/README.md`), con `-DRELEASE=1`:
niente tasti F di debug, numero di stanza e strisce bianche dei tempi. Va rilanciato prima di ogni pubblicazione.

## Test senza interazione (VICE)

**Una sola istanza di VICE alla volta** (richiesta di Tex): mai prove in parallelo. Più stanze si
provano in sequenza, e prima di aprirne una nuova si chiude quella aperta da Claude (mai quelle
aperte da Tex).

```sh
x64sc -default -silent -sounddev dummy -warp -autostartprgmode 1 \
  -autostart Hero.prg -limitcycles 15000000 -exitscreenshot shot.png
```

Exit code 1 è normale. Per provare una stanza: compilare una copia con `start_room`
(in `variables.asm`) impostato alla stanza voluta (`tools/perf/bench.py` lo fa da solo).
Partenza normale: livello 1 (`current_level` `$01`, `start_room` `$00`); se si
cambiano per una prova, rimetterli prima del commit. All'avvio la stanza di partenza mostra
"LEVEL n" per 3 secondi (`.f_level_text_*` in `title.asm`, posizione `LEVEL_TEXT_ROW/COL`).
Stanze con nemici nel livello 1: 1 (generator), 2 (reaver, hunter), 3 (drone, reaver, summoner),
4 (drone, reaver), 5 (drone, crusher), 7 (3 drone), 9 (2 drone, reaver).

## Materiale originale

Gioco originale **v6 (9 marzo 2025)** da `~/C64/hero` (la cartella `~/C64/Hero` è la vecchia v4):
sorgenti Game Maker in `resources/original/source/` (`hero.gmd` GM 5.3A leggibile, `hero.gmk`
GM 7, `LEGAL.txt`, `manual.txt`, `hero_gmd_extracted.txt` con tutto il GML estratto), musiche
XM in `resources/original/music/`, effetti in `resources/original/sound/`.
Analisi del comportamento originale (velocità, cicli, HP dei nemici) in
`docs/claude/original-gml-analysis.md`. **Crediti obbligatori**: "Game design, script, code,
graphics, SFX, music: Daniel Remar".
**Musica attuale del port**: "Chubby Chubby SID Chip" di **Richard Bayliss** (2014 The New Dimension),
`resources/Chubby_Chubby_SID_Chip.sid`, accreditata nel titolo (`info_text_title`): se si cambia brano, cambiare anche il nome.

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
   dati, tutti i livelli compressi in memoria, decompressa solo la stanza corrente. Oggetti per stanza
   come dati: fatti barriere e supergun, stesso meccanismo per tutti i livelli (la mappa contiene solo
   i muri, scelta di Tex); anche porte, uscite e checkpoint.
2. ~~Movimento nemici come nell'originale~~ (fatto). Proiettili nemici: fatti generator, hunter e
   annihilator.
3. ~~Spawner/summoner~~ (fatto).
4. ~~Eroe e proiettili su `char_attr`~~ (fatto).
