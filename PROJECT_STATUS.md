# PROJECT_STATUS.md

Aggiornato: 2026-12-04 · Branch: `claude/sweet-lovelace-gf2qdv`

## Completato e verificato
- Ricerca fonti reali (`DATA_SOURCES.md`): GTA Town (8 JSON), GTA6Help (places/categories), vice-city.app (API letta, non integrabile gratis).
- `ViceCityKit` (Linux, Swift 6.0.3): coordinate (formula GTA Town→metri verificata su 1028 coppie), parser lossy, `PlaceDeduper`+`ChangeSet`, `SearchIndex` (IT→EN, typo), `SourceManager` (cache, ETag, retry, offline), `FileDatasetStore`. **26/26 test passati.**

## Scritto ma NON verificato (nessun Xcode qui)
- App SwiftUI: Home, Mappa (Canvas, cluster, livelli, schede), Garage, Personaggi, Esplora, Database, Fonti e aggiornamenti, Ricerca globale, preferiti/completati/note (SwiftData). Solo `swiftc -parse` OK.
- Workflow `tests.yml` e `build-ipa.yml` (YAML valido, mai eseguiti). `project.yml` XcodeGen non provato.

## Mancante / lacune dichiarate
- Base cartografica (tile/immagine con licenza): nessuna. Mappa = griglia + confini.
- Mod per veicolo → officina → mappa; catalogo estetico Jason/Lucia; loot con ricompense; easter egg con stato confermato/ipotesi: **nessuna fonte importabile verificata** (UI mostra stato vuoto motivato).
- vice-city.app: serve chiave + piano Developer. GTABase/GTA6Intel/leonidatool/fullsweepmap/MapGenie/gta6map: non verificate.
- Nessun test UI; nessuna icona app; nessun CloudKit; nessun Keychain (non servono chiavi finora); mappa non testata per prestazioni con 10k marker.
- IPA: senza Secrets esce non firmato; `workflow_dispatch` di `build-ipa.yml` richiede il file su `main`.

## Prossimo task
1. Push → leggere esito di `tests.yml` (`app-compile`) e correggere gli errori di compilazione SwiftUI.
2. Provare su iPhone/simulatore: mappa (fluidità, tap, richieste da altre schede), ricerca, offline.
3. Trovare una base mappa lecita; valutare chiave vice-city.app per mod/outfit; test UI dei flussi principali.
