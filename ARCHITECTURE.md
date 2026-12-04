# ARCHITECTURE.md

Swift 6.0, iOS 17+, SwiftUI, Observation, SwiftData (solo progressi). Nessuna dipendenza esterna. Progetto Xcode generato da `project.yml` (XcodeGen); non committare `.xcodeproj`.

```
Package.swift              ViceCityKit (Foundation-only) + test
Sources/ViceCityKit/
  Geo/GameCoordinate       metri di gioco, da pixel GTA Town, normalizzate
  Geo/MapTiles             schema tile 256 px z0–5 → URL api.gtadb.org/staticmap
  Cache/ResourceCache      cache disco per immagini/tile (dedup, 404, LRU)
  Model/                   Catalog (Vehicle, Weapon, Mission, Cheat, Trophy, Challenge), MapModels, Provenance/Trust
  Sources/                 SourceCatalog, SourceManager (JSON), Parsers, OnDemandDetails (GTA Town API, gtadb, WorkshopLinker), ViceCity (client+sync), JSONValue
  Style/                   modelli e parser di abbigliamento, capelli/tatuaggi, parti e build veicolo, indici GTA6Help (HTMLScan = lettura HTML minima)
  Story/                   guide, soldi, perdibili, rapine, casseforti, luoghi GTA Town (StoryParsers)
  Localization/            Italian.swift: etichette italiane
  Normalize/               TextNormalizer, PlaceDeduper (+ChangeSet)
  Search/                  SearchIndex (prefisso, sinonimi IT→EN, typo), SearchDocuments
Tests/ViceCityKitTests/    60 test, Fixtures/ = estratti reali minimi delle fonti
App/Sources/
  Theme/                   palette Vice City, pannelli, StatBar, AttributionLink, CachedImage
  Map/TileLoader           tile in memoria (tetto 160) da ResourceCache
  Data/AppStore            stato app: carica da cache poi rete, parsing fuori dal main actor, indice ricerca
  Data/Progress            ProgressEntry (SwiftData) + ProgressControls
  Features/                Root(tab+Route), Home, Map, Garage, Characters, Explore, Database(+Fonti, chiave vice-city), GlobalSearch, Details, VCViews, StyleViews (capi, capelli, tatuaggi, parti, build), HubViews (segreti/soldi/proprietà), StoryViews (capitoli, soldi, rapine, casseforti)
```

## Flusso dati
`SourceManager.load` (cache/ETag/retry) → `GTATownParser`/`GTA6HelpParser` (lossy: elementi rotti contati, non fatali) → modelli interni → `PlaceDeduper.merge` → `SearchIndex`. `AppStore.start`: prima cache (offline), poi rete; confronto `ChangeSet` per "aggiornamenti recenti".

## Decisioni
- **Mappa custom (Canvas) in coordinate di gioco**, non MapKit/MapLibre: i dati sono in metri di gioco. Base = immagini `api.gtadb.org/staticmap` scaricate a tile (256 px, z0–5) solo per l'area visibile, con livelli inferiori come fallback mentre arrivano; marker sopra, in cluster nello spazio schermo (celle 44 pt). MapLibre scartato: nessun servizio di tile vettoriali/PMTiles disponibile, i tile raster diretti di gtadb rispondono 403.
- **Immagini mai nell'app**: scaricate su richiesta e cache su disco (Caches), eliminabili dalle Fonti. URL candidati in ordine (`firstAvailable`).
- **Segreti**: la chiave vice-city sta nel Keychain; la sincronizzazione parte all'avvio solo se la chiave c'è e rispetta la quota.
- **Dedup**: nome normalizzato + ≤10 m + nessuna fonte in comune; vince il `Trust` più alto, le altre fonti si accodano a `provenance`. Punti vicini della stessa fonte restano separati (es. due casseforti).
- **Trust**: gtavimap/gtadb = community; posizioni a mano di GTA6Help = unverified. Un dato con trust minore non sovrascrive uno maggiore.
- **GTA Town mappa disattivata di default** (licenza non chiara per app). GTA6Help come base mappa (riuso esplicito con credito).
- **Pagine HTML pubbliche** (GTA6Help, GTA Town) lette solo dal `SourceManager` con `Accept: text/html`, intervallo minimo 3–7 giorni ("Aggiorna ora" non le forza), parser lossy con fixture reali. Nessuna chiave.
- **vice-city.app** (facoltativa): sync incrementale a piccoli passi (5 req/g col piano gratuito), stato per collezione su file; senza chiave resta inattiva.
- **Mappa**: marker con glifo SF per categoria (`Glyphs.swift`), cluster più larghi a zoom basso, nomi solo da zoom alto, filtri rapidi per gruppo, ricerca sulla mappa, accensione di un gruppo senza categorie rumorose.
- **Spoiler**: flag fonte + note sensibili coperte; toggle globale in Database.
- **SwiftData** solo per preferiti/completati/posseduti/note; chiave `"<tipo>:<id>"`. CloudKit non attivato (richiede account/capability).
- **Font**: system rounded heavy italic (nessun font con licenza da gestire). Liquid Glass limitato a `.ultraThinMaterial` (tab bar, controlli mappa).
- Ricerca: indice in memoria, sinonimi italiani, typo-tolerance solo se nessun match diretto.
