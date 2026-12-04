# DATA_SOURCES.md

Ultima verifica: **2026-12-04** (richieste reali, nessun endpoint presunto). Registrati in `SourceCatalog.swift`.
Principio: **nulla è incluso nell'app**. Dati e immagini si scaricano quando servono (`SourceManager` per JSON, `ResourceCache` per immagini/tile) e restano in cache su disco per l'uso offline.

## Integrate

### GTA Town
- **File dati** `https://gtatown.com/creators/data/<nome>.json` (nessuna chiave, ETag): vehicles 560, weapons 208, missions 198, cheats 61, trophies 55, challenges 80; locations 3600 / collectibles 5273 (community, vedi sotto). Busta `{source,title,url,licence,attribution,updated,count,fields,entries[]}`.
- **API v1** `https://gtatown.com/api/v1` (OpenAPI `/api/v1/openapi.json`, nessuna chiave, "cite Source: GTA Town + url"). Usata su richiesta all'apertura della scheda: `/vehicles/{slug}` → `based_on`, `how_to_get[{method,text,vendor,price}]`, `note`, `share_card`; `/weapons/{slug}` → `where[{area,text}]`, `attachments`, `unlock`. Cache 7 giorni. Altri endpoint (`/map`, `/route`, `/footage`, `/me/*` con account) non usati.
- **Immagini**: `https://gtatown.com/img/pc/vehicles/<slug>-588.webp` / `-294.webp` (~53% dei veicoli), altrimenti `share_card` (`/og/vehicle/<slug>.jpg`, `/og/weapon/<slug>.jpg`). Pubbliche, scaricate a richiesta; © Rockstar Games.
- **Veicolo → officina → mappa**: il campo `summary` di 128 veicoli contiene "modded at <officina>"; il nome si abbina ai luoghi `mod-shops` di GTA6Help (`WorkshopLinker`). Nessun dato di singole modifiche (cerchi, paraurti, prezzi) esiste nelle fonti.
- **Licenza** (v1.1): app/video/fogli gratis con credito `Source: gtatown.com`; siti web: link `Data: GTA Town` per record, re-sync ≤30 giorni. **Vietati** rivendita, dataset autonomo, training AI, ri-hosting dei file. Rispettare `spoiler`.
- **locations/collectibles** = "community map data, not ours to license" → fonte `gtatown-map` **spenta di default**. Coordinate `map_x/map_y` = pixel mappa: `x = map_x/2 − 16384`, `y = 16384 − map_y/2` (verificato su 1028 luoghi in comune con gtadb: mediana 0,5 m, p90 0,7 m).

### GTA6Help Map Data — `https://gta6help.com/map/data/`
Statico, ETag, CORS aperto, nessuna chiave. `places.json` (10.247 luoghi, 97 categorie) e `categories.json`. **x,y = metri di gioco** (Leonida: x −10400…3200, y −8200…10400); `realLat/realLng` NON sono posizioni di gioco. Chiave luogo `gtadb:L<n>` = id landmark gtadb. Solo nomi/categorie/posizioni.
Credito per `source`: gtavimap (GTAVIMap by jeanropke), gtadb (CC BY 4.0), gta6help (libero con credito; posizioni negozi/car meet approssimate). robots.txt: `/map/data/` consentito. I tile `gta6help.com/images/map/tiles/…` esistono (200) ma **non sono usati**: licenza non dichiarata; si usa la fonte originale gtadb.

### gtadb.org — mappa base e landmark
- **Mappa**: `https://api.gtadb.org/staticmap?gta=6&x=<m>&y=<m>&w=<px>&h=<px>&scale=<px/m>` (documentato su api.gtadb.org; sperimentale; "Authentication/Rate limits/ToS: currently none"). `scale` ammesso **0,001–1,0** (>1 → HTTP 400); w/h fino ad almeno 2048. Risponde JPEG, `cache-control: no-cache`. L'app richiede tile da 256 px (schema 4×2^z, z=0…5, 1 m/px al livello 5), uno per area visibile, e li tiene in cache. I tile diretti `maps.gtadb.org/tiles/…` rispondono **403** e non sono usati (nessun aggiramento).
- **Landmark** `https://api.gtadb.org/landmarks?gta=6&id=L25` → `ig_address, ig_photo, rl_address, rl_photo (raw.githubusercontent.com/rolux/gtadb.org), types`. Usato su richiesta nella scheda del luogo (cache 30 giorni). Credito: "GTA VI Landmarks Data (CC BY 4.0), map.gtadb.org", "Map: gtadb.org".
- faq.gtadb.org: "Can I reuse something I found on your website? Yes… Public domain, unless otherwise stated"; mappa tracciata a mano; fair use dichiarato dagli autori (resta © Rockstar il soggetto).

### vice-city.app — `https://vice-city.app/api/v1` (OpenAPI 3.1: `/openapi.json`)
Header `x-api-key`. `vc_demo` restituisce solo 5 risultati. **Piano gratuito: 5 richieste/giorno, 25 per pagina**, senza mappa GeoJSON/export/change feed; Developer €4.99/mese (1.000 req/g, 200/pagina, export). robots.txt vieta `/api/v1/` ai crawler: si usa **solo con chiave personale**, mai senza. Collezioni (4 dic 2026): vehicles 434, weapons 258, outfits 15, clothing-stores 46, secrets 109, heists 64, codes 50, fences 7, properties 25, activities 41, collectibles 109, gallery 733, … Paginazione `limit`, `cursor` (`links.next_cursor`); header `RateLimit-Remaining`.
Implementato: `ViceCitySync` (chiave in Keychain, ≤5 richieste per esecuzione, riprende dal cursore, si ferma su quota/401/429, rinfresco dopo 7 giorni) per outfits, clothing-stores, heists (con `position` x,y in metri e `take_min/take_max`), codes (codici coperti), fences, secrets (con `status` in-game/rockstar/trailer/community, `image`, `image_credit`), properties, activities, collectibles. Con la chiave gratuita le ~14 pagine iniziali richiedono 3 giorni. Credito visibile "Data: vice-city.app".

## Solo collegamento (nessuna estrazione)
| Sito | Esito 4 dic 2026 |
|---|---|
| GTABase | nessuna API/export ufficiale (`/gta-6/map/` serve un manifest di tile proprio); non si fa scraping |
| GTA6Intel | termini vietano scraping; `/api/` escluso da robots; nessuna API pubblica |
| FullSweep | nessuna API pubblica (`/api` → not_found; API a pagamento) |
| MapGenie | Ziff Davis vieta estrazione automatica e dataset |
| leonidatool.com | pagina vuota |
| gta6map.com | dominio parcheggiato/in vendita |
Nella schermata Fonti hanno un pulsante per aprire il sito.

## Lacune dichiarate
Catalogo modifiche per veicolo (cerchi, paraurti, spoiler, prezzi); acconciature/barbe/trucco/tatuaggi/capi con prezzo di Jason e Lucia (GTA Town: 1.467 capi solo sul sito; vice-city.app ha outfit e negozi); easter egg con stato per i punti delle mappe community. Mai inventati: la UI mostra stato vuoto motivato.

## Aggiornamento
`SourceManager`: 24 h minimo per dataset, ETag/If-Modified-Since → 304, retry 2× con backoff (Retry-After), mai sovrascrivere la cache con vuoto/errore, `ChangeSet` dopo il download. `ResourceCache`: max 4 richieste parallele, dedup, 404 ricordati 7 giorni, tetto 250 MB con eviction LRU. Verifica endpoint: `tests.yml` con `live=true`.
