# Giocatore automatico (VICE)

Gioca Hero in VICE (PAL) per verificare che ogni livello si possa attraversare, e quanto comodamente.
**Il codice del gioco non viene toccato**: lo script compila la build pubblica (`-DRELEASE=1`, come
`tools/make_release.sh`) con l'elenco dei simboli, muove il joystick scrivendo `$DC00` (la porta A del CIA
è tutta in uscita: quello che il gioco legge lì è ciò che il joystick tirerebbe a zero) e dopo ogni frame
legge lo stato dalla memoria (checkpoint su `game_irq_end`, monitor binario di VICE).
Invincibilità = il trucco del gioco RGIOSA (`cheat_safe` = 1).

```sh
python3 tools/bot/play.py --level 1 --levels 6 --out /tmp/hero_bot          # tutto il gioco
python3 tools/bot/play.py --level 7 --out /tmp/hero_bot_x                    # livello X
python3 tools/bot/play.py --level 1 --levels 6 --watch                       # da guardare, a velocità normale
```

Opzioni: `--max-frames` (per livello), `--port` (monitor binario; una porta diversa per ogni istanza),
`--debug` e `--trace F0 F1` (stato frame per frame).
Uscita in `--out`: `log.txt`, `report.json` (per livello: finito, frame, stanze, urti, stanze con
passaggi larghi una colonna), una foto di ogni stanza nuova (`L<livello>_R<stanza>.png`).

Come gioca:
- mappa del livello dal progetto CharPad (muri) più gli oggetti della tabella (barriere, porte, muro
  crepato solidi finché chiusi); le stanze già viste come erano sullo schermo (con `char_attr`);
- percorso sulle posizioni dell'eroe (1 colonna × 3 righe, il suo riquadro quando è allineato) verso
  un varco nel bordo esterno; nella stanza resta lontano dai bordi dove il gioco cambia stanza;
- se l'uscita è chiusa cerca il più piccolo insieme di oggetti da aprire e chi li apre (generator →
  barriere, boss → porte, boss con il bit 6 → muro crepato), raggiungibile adesso; ci va, si mette
  sulla riga centrale del bersaglio con la linea di tiro libera e spara; nel livello 6 il Tetron.
- i nemici nelle caselle non sono nell'ordine della tabella: il bersaglio si riconosce dallo sprite.

Limiti: non schiva (è invincibile), insegue male i boss che si muovono molto (annihilator del livello 5).
Nota: nella build di sviluppo il numero della stanza copre due muri in alto a sinistra e lì l'eroe passa;
per questo il giocatore usa la build pubblica.
