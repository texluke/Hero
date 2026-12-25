# Stato dei lavori (25 dicembre 2026)

Da leggere per riprendere. Il funzionamento del motore è in `CLAUDE.md`; qui solo il punto a cui siamo.
Branch: `main` (il branch di sviluppo è stato unito e cancellato il 23/12/2026).

## Fatto
- Livelli 1–6 dai dati di Remar (muri, nemici, barriere, supergun), partenza nell'intestazione.
- 7 nemici per stanza (multiplexer), HUD con 5 barre e 3 vite, urti, game over.
- Oggetti per stanza come tabella (`.f_place_objects`), uguale per tutti i livelli.
- Tasti di debug: F3 livello indietro, F5 avanti, F7 ricarica (`LEVEL_KEYS` in `main.asm`).
- Spari corretti ai bordi dello schermo e azzerati al cambio stanza.

- Tetron disegnato e in movimento nella stanza 4 del livello 6 (`src/tetron.asm`), con laser, 128 colpi, morte e testo finale.
- Annihilator nei livelli 3–5 (si muove, si distrugge).
- Generator ridisegnato e animato come nell'originale; tutti gli sprite in `hero.spd` (`tools/sprites/pack_sprites.py`).
- Colpi dei nemici (`src/eshot.asm`): fatti generator, hunter, annihilator, summoner (che evoca anche droni e reaver).
- Istruzioni nel titolo (tasto I, `src/info.asm`).
- Porte aperte dal boss e uscite verso il livello successivo.

- Eroe ridisegnato dall'originale, riquadro di collisione 8×16 unico per tutto, sparo all'altezza della canna.
- Puntini del jetpack (`src/flame.asm`).
- Checkpoint (`src/checkpoint.asm`), 12 in tutto, nelle stanze dell'originale.

- NTSC (25/12/2026): rilevato all'avvio, 1 frame su 6 senza logica e musica, stessa velocità del PAL; provato da Tex fino al livello 4.
- Giocatore automatico (`tools/bot/`, 25/12/2026): gioca la build pubblica in VICE senza toccare il codice
  (joystick da `$DC00`, invincibilità RGIOSA). Risultato: livelli 1–6 (Tetron compreso) e livello X finiti,
  generator → barriere, boss → porte, boss del muro crepato → uscita; nessun passaggio largo una sola
  colonna, 4 urti in tutto. Tempi di gioco: 25, 51, 59, 58, 149, 28 s; X 78 s.
  Trovato solo nella build di sviluppo: il numero della stanza copre due muri in alto a sinistra e lì si
  passa (nelle stanze in alto si esce dal livello); la build pubblica non lo scrive.

## Prossimo passo: da scegliere con Tex
Bonus mappa nei livelli 4 e 5: fatto, provato da Tex, in `main`.
Livello X e trucchi (branch `level-x`, 24/12/2026): fatti; Tex ha finito il livello X in una copia con 3 soli
nemici, con tutti e 42 è ancora da finire. Pausa con P. Idea proposta: modalità "Original" (un colpo = una vita persa).
Mancano: difficoltà Easy, finale animato. Parti mobili: non si fanno (scelta di Tex), si sostituiscono in modo sensato.
Memoria per il codice: circa 8201 byte liberi (stanze compresse meglio il 23/12/2026: solo i byte diversi da quelli sopra).

Stanze nei dati originali:

| Livello | Uscita (`goal`) | Porte (`door_s`) | Checkpoint | Annihilator |
|---|---|---|---|---|
| 1 | 3 | 3 | 4 | - |
| 2 | 3 | 4 | 8 | - |
| 3 | 1 | 3 | 4, 13, 16 | 3 |
| 4 | 3 | 21, 34 | 15, 18, 33 | 8, 13, 22, 24, 26, 28 |
| 5 | 8 | 4, 38, 59, 60 | 4, 27, 39, 51 | 13, 23, 25, 31 |

Le parti mobili sono gli oggetti `mov_NN`.

## Da decidere con Tex
- (fatto) Un nemico o un suo colpo toglie una barra, poi un secondo di invulnerabilità. Cuori per ricaricare.

## Non ancora provato
- Seconda partita dopo un game over; F5 dal livello 6 al livello 1.
- Colpo in volo durante il cambio stanza.
- `tools/perf/bench.py` e `prof.py` dopo le modifiche al motore.

## Attenzione
- `make_from_original.py --force` cancella i ritocchi fatti in CharPad.
- La mappa del livello 1 disegnata da Tex è nel commit `ff7dee3`.
