# PROJECT_STATUS.md

Aggiornato: 2026-12-04 · Branch: `claude/sweet-lovelace-gf2qdv`

## Completato e verificato
- Fonti reali verificate (`DATA_SOURCES.md`): GTA Town (8 JSON + API v1), GTA6Help (places/categories), gtadb (tile mappa via staticmap, landmark), vice-city.app (API con chiave personale).
- `ViceCityKit` su Linux (Swift 6.0.3): coordinate, tile, parser lossy, `PlaceDeduper`+`ChangeSet`, `SearchIndex`, `SourceManager`, `ResourceCache`, dettagli on-demand, client/sync vice-city. **52/52 test passati** (parser su fixture reali di pagine HTML; 2 test di carico: 10.000 luoghi dedup 0,14 s, indice 15.000 documenti 0,84 s). I parser, provati sulle pagine reali complete, restituiscono esattamente i conteggi dei siti: 1.467 capi (896 Jason / 956 Lucia), 726 tatuaggi, 220 acconciature, 86 parti su Vitello, 166 build, 26 segreti.
- CI `tests.yml`: `kit` e `app-compile` (xcodebuild Simulator) **verdi** sul commit `9e6bee8`.

## Scritto, verifica in corso
- Test UI (`App/UITests`, 3 test: tab, campo chiave in Fonti, ricerca) e job `ui-tests`: mai eseguiti finché non gira la CI.
- Icona app (`App/Resources/Assets.xcassets`, 1024 px generata, nessun asset di terzi).

## Aggiunto in questo giro (senza chiavi)
- Personalizzazioni veicolo: parti e prezzi per categoria + officina specialista sulla mappa (GTA Town, su richiesta) e 166 build di giocatori con vernice/cerchi/parti.
- Jason e Lucia: catalogo capi con colori, prezzi, negozi sulla mappa e "posseduto"; acconciature, colori, barba, 726 tatuaggi per zona.
- Easter egg/soldi/proprietà: indici GTA6Help con stato dichiarato (Confirmed/Reported) e link all'originale.
- vice-city.app resta facoltativa; l'app è completa senza chiave.
- Icona nuova (tramonto, sole a strisce, palme, "VC" neon).
- Non ancora verificato: l'UI nuova compila solo se la CI lo conferma (vedi sotto).

## Funzioni
Mappa con base gtadb (tile on-demand in cache), livelli/filtri/cluster/schede, preferiti/completati/note (SwiftData), garage con vicolo veicolo→officina→mappa, personaggi, esplora (easter egg, loot, collezionabili, acrobazie, attività), database (armi, missioni, trucchi, trofei, sfide), ricerca globale IT/EN, offline da cache, fonti con aggiornamento differenziale, chiave vice-city nel Keychain, spoiler nascosti di default.

## Lacune dichiarate (nessuna fonte verificata, mai inventate)
- Parti veicolo: solo dove la scheda GTA Town le elenca; cerchi/colori solo nelle build dei giocatori. Nessun catalogo trucco.
- Easter egg: stato solo dagli indici GTA6Help (tutti "Reported") e, con chiave, vice-city.app.
- Le pagine HTML lette (GTA6Help, GTA Town Style/Garage) non hanno licenza esplicita per i dati: uso personale con credito e link, fonte spegnibile (vedi `DATA_SOURCES.md`).
- Link-only: GTABase, GTA6Intel, FullSweep, MapGenie (termini vietano estrazione); leonidatool.com vuoto; gta6map.com parcheggiato.
- Nessun CloudKit (richiede account/capability Apple). Prestazioni su dispositivo non misurate.
- IPA: senza Secrets esce non firmato; `workflow_dispatch` di `build-ipa.yml` richiede il file su `main` (ancora vuoto).

## Prossimo task
1. Unire il branch in `main`, poi lanciare `build-ipa.yml`; aggiungere i Secrets per l'IPA firmato.
2. Provare su iPhone: fluidità mappa, tile, ricerca, offline; inserire la chiave vice-city.app.
