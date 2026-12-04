# PROJECT_STATUS.md

Aggiornato: 2026-12-04 · Branch: `claude/sweet-lovelace-gf2qdv`

## Completato e verificato
- Fonti reali verificate (`DATA_SOURCES.md`): GTA Town (8 JSON + API v1), GTA6Help (places/categories), gtadb (tile mappa via staticmap, landmark), vice-city.app (API con chiave personale).
- `ViceCityKit` su Linux (Swift 6.0.3): coordinate, tile, parser lossy, `PlaceDeduper`+`ChangeSet`, `SearchIndex`, `SourceManager`, `ResourceCache`, dettagli on-demand, client/sync vice-city. **45/45 test passati** (inclusi 2 test di carico: 10.000 luoghi dedup <5 s, indice 15.000 documenti <3 s; misurati 0,14 s e 0,84 s).
- CI `tests.yml`: `kit` e `app-compile` (xcodebuild Simulator) **verdi** sul commit `9e6bee8`.

## Scritto, verifica in corso
- Test UI (`App/UITests`, 3 test: tab, campo chiave in Fonti, ricerca) e job `ui-tests`: mai eseguiti finché non gira la CI.
- Icona app (`App/Resources/Assets.xcassets`, 1024 px generata, nessun asset di terzi).

## Funzioni
Mappa con base gtadb (tile on-demand in cache), livelli/filtri/cluster/schede, preferiti/completati/note (SwiftData), garage con vicolo veicolo→officina→mappa, personaggi, esplora (easter egg, loot, collezionabili, acrobazie, attività), database (armi, missioni, trucchi, trofei, sfide), ricerca globale IT/EN, offline da cache, fonti con aggiornamento differenziale, chiave vice-city nel Keychain, spoiler nascosti di default.

## Lacune dichiarate (nessuna fonte verificata, mai inventate)
- Catalogo modifiche per veicolo (cerchi, paraurti, prezzi); acconciature/tatuaggi/capi con prezzo di Jason e Lucia.
- Stato confermato/ipotesi degli easter egg solo per i segreti vice-city.app (serve chiave).
- Link-only: GTABase, GTA6Intel, FullSweep, MapGenie (termini vietano estrazione); leonidatool.com vuoto; gta6map.com parcheggiato.
- Nessun CloudKit (richiede account/capability Apple). Prestazioni su dispositivo non misurate.
- IPA: senza Secrets esce non firmato; `workflow_dispatch` di `build-ipa.yml` richiede il file su `main` (ancora vuoto).

## Prossimo task
1. Unire il branch in `main`, poi lanciare `build-ipa.yml`; aggiungere i Secrets per l'IPA firmato.
2. Provare su iPhone: fluidità mappa, tile, ricerca, offline; inserire la chiave vice-city.app.
