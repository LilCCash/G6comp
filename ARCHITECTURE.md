# ARCHITECTURE.md

Swift 6.0, iOS 17+, SwiftUI, Observation, SwiftData (solo progressi). Nessuna dipendenza esterna. Progetto Xcode generato da `project.yml` (XcodeGen); non committare `.xcodeproj`.

```
Package.swift              ViceCityKit (Foundation-only) + test
Sources/ViceCityKit/
  Geo/GameCoordinate       metri di gioco, da pixel GTA Town, normalizzate, tile 
  Model/                   Catalog (Vehicle, Weapon, Mission, Cheat, Trophy, Challenge), MapModels, Provenance/Trust
  Sources/                 SourceCatalog (fonti+dataset verificati), SourceManager (rete+cache), Parsers
  Normalize/               TextNormalizer, PlaceDeduper (+ChangeSet)
  Search/                  SearchIndex (prefisso, sinonimi IT→EN, typo), SearchDocuments
Tests/ViceCityKitTests/    26 test, Fixtures/ = estratti reali minimi delle fonti
App/Sources/
  Theme/                   palette Vice City, pannelli, StatBar, AttributionLink
  Data/AppStore            stato app: carica da cache poi rete, parsing fuori dal main actor, indice ricerca
  Data/Progress            ProgressEntry (SwiftData) + ProgressControls
  Features/                Root(tab+Route), Home, Map, Garage, Characters, Explore, Database(+Fonti), GlobalSearch, Details
```

## Flusso dati
`SourceManager.load` (cache/ETag/retry) → `GTATownParser`/`GTA6HelpParser` (lossy: elementi rotti contati, non fatali) → modelli interni → `PlaceDeduper.merge` → `SearchIndex`. `AppStore.start`: prima cache (offline), poi rete; confronto `ChangeSet` per "aggiornamenti recenti".

## Decisioni
- **Mappa custom (Canvas) in coordinate di gioco**, non MapKit/MapLibre: i dati sono in metri di gioco e non esistono tile con licenza verificata; MapLibre aggiungerebbe una dipendenza senza base map. Cluster in spazio schermo (celle 44 pt). Quando c'è una base con licenza: layer immagine/tile prima dei marker (`tilePixel`).
- **Dedup**: nome normalizzato + ≤10 m + nessuna fonte in comune; vince il `Trust` più alto, le altre fonti si accodano a `provenance`. Punti vicini della stessa fonte restano separati (es. due casseforti).
- **Trust**: gtavimap/gtadb = community; posizioni a mano di GTA6Help = unverified. Un dato con trust minore non sovrascrive uno maggiore.
- **GTA Town mappa disattivata di default** (licenza non chiara per app). GTA6Help come base mappa (riuso esplicito con credito).
- **vice-city.app non integrata**: piano gratuito 5 req/g.
- **Spoiler**: flag fonte + note sensibili coperte; toggle globale in Database.
- **SwiftData** solo per preferiti/completati/posseduti/note; chiave `"<tipo>:<id>"`. CloudKit non attivato (richiede account/capability).
- **Font**: system rounded heavy italic (nessun font con licenza da gestire). Liquid Glass limitato a `.ultraThinMaterial` (tab bar, controlli mappa).
- Ricerca: indice in memoria, sinonimi italiani, typo-tolerance solo se nessun match diretto.
