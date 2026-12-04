# DATA_SOURCES.md

Ultima verifica: **2026-12-04** (richieste reali, nessun endpoint presunto). Registrati in `SourceCatalog.swift`.

## Integrate

### GTA Town — `https://gtatown.com/creators/data/<nome>.json`
Nessuna chiave. Busta: `{source,title,url,licence,attribution,updated,count,fields,entries[]}`. Supporta ETag/Last-Modified. "Please cache."
| File | Righe | Campi (`fields`) |
|---|---|---|
| vehicles | 560 | slug,name,type,class,manufacturer,speed,acceleration,handling,offroad,strength,top_speed_mph,seats,drivetrain,price,real_life,edition,mode,spoiler,summary,url |
| weapons | 208 | slug,name,class,manufacturer,damage,fire_rate,accuracy,range,clip_size,price,unlock,attachments,real_life,edition,spoiler,summary,url |
| missions | 198 | slug,name,order,chapter,protagonist,spoiler,summary,url |
| cheats | 61 | slug,name,category,effect,inputs,hold,phone_number,platforms,disables_trophies,disables_saving,spoiler,url |
| trophies | 55 | slug,name,description,grade,gamerscore,hidden,missable,spoiler,url |
| challenges | 80 | slug,name,category,requirement,target,missable,quick_win,spoiler,url |
| locations / collectibles | 3600 / 5273 | slug,name,category,type,set,number,area,county,map_x,map_y,url,sources |

**Licenza** (v1.1, 2026-12-02): app/video/fogli: gratis con credito `Source: gtatown.com`. Siti web: link `Data: GTA Town` a ogni record (`url`), re-sync ≤30 giorni. **Vietati**: rivendita, dataset/feed autonomo, training AI, ri-hosting dei file. Rispettare `spoiler`. L'export veicoli *con chiave* è un'altra cosa e non è usato.
**locations/collectibles**: "community map data, not ours to license" → fonte `gtatown-map` **disattivata di default**; ogni riga cita le sue fonti. Coordinate `map_x/map_y` = pixel mappa: `x = map_x/2 − 16384`, `y = 16384 − map_y/2` (verificato su 1028 luoghi in comune con gtadb: mediana 0,5 m, p90 0,7 m, 99,5% <30 m; scarto = arrotondamento).
Non nei file: prezzi/mod per veicolo, capi/acconciature/tatuaggi (1.467 capi solo sul sito).

### GTA6Help Map Data — `https://gta6help.com/map/data/`
Nessuna chiave, CORS aperto, file statici con ETag. `places.json` (10.247 luoghi, 97 categorie) e `categories.json`; per categoria `<slug>.json`/`.csv`. Aggiornato 2026-11-30.
Luogo: `key,name,category,categoryName,group,x,y,area,near,note,realPlace,realLat,realLng,mapUrl,pageUrl,source`. **x,y = metri di gioco** (est/nord, origine centro griglia 32768 m; Leonida: x −10400…3200, y −8200…10400). `realLat/realLng` NON sono posizioni di gioco.
Tile: `4×2^z` tile 256 px per lato, livello 5 = 1 m/px (formula in `GameCoordinate.tilePixel`); **l'URL dei tile non è documentato né verificato** (`/map/tiles/...` → 404): nessuna mappa base integrata.
Licenza/credito per `source`: `gtavimap` (GTAVIMap by jeanropke, solo nomi/categorie/posizioni; "reuse… subject to the rights of the game's owners"), `gtadb` (CC BY 4.0, map.gtadb.org), `gta6help` (libero con credito + link a gta6help.com/map/data/; posizioni negozi/car meet **approssimate**).
Categorie usate dall'app: `mod-shops`(14) `pay-n-spray` `garages`(21) `barbers`(18) `tattoos`(11) `safes`(342) `banks`(21) `easter-eggs`(30) `standout-vehicles`(67) più gruppi abbigliamento (6 categorie).

## Non integrate (motivo)
- **vice-city.app** — API `https://vice-city.app/api/v1`, OpenAPI 3.1 in `https://vice-city.app/openapi.json`, header `x-api-key`. Chiave demo `vc_demo` (solo 5 risultati). Piano gratuito: **5 richieste/giorno**, 25 risultati/pagina, niente mappa GeoJSON/export/change feed; Developer €4.99/mese (1.000 req/g). Non sufficiente per sincronizzare i cataloghi → serve chiave personale in Keychain + piano Developer. Collezioni: 34, 3.758 voci. Non implementata.
- **GTABase, GTA6Intel, leonidatool, fullsweepmap, gtadb.org (sito), MapGenie, gta6map.com** — non verificate in questa sessione: nessuna API/export ufficiale accertata. Non usarle senza verificare licenza e termini; mai scraping né aggiramento di protezioni. `map.gtadb.org` è già coperta indirettamente da GTA6Help (CC BY 4.0).
- **Tile mappa base** — nessuna sorgente con licenza verificata. Mappa = griglia di gioco + confini + marker. Da trovare/ottenere in modo lecito.
- **Catalogo mod per veicolo, capi/acconciature/tatuaggi Jason & Lucia, prezzi mod, rapine/loot con ricompense, easter egg con stato "confermato/ipotesi"** — nessun dataset scaricabile verificato. Le UI lo dichiarano; integrare quando esiste una fonte lecita (o inserimento manuale).

## Aggiornamento
`SourceManager`: intervallo minimo 24 h per dataset, richieste condizionali (ETag/If-Modified-Since → 304), retry 2× con backoff (Retry-After per 429), mai sovrascrivere la cache con risposte vuote/errori. Diff dopo il download (`ChangeSet`). Verifica endpoint reali: workflow `tests.yml` con `live=true`.
