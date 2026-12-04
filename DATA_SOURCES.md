# DATA_SOURCES.md

Ultima verifica: **2026-12-04** (richieste reali, nessun endpoint presunto). Registrati in `SourceCatalog.swift`.
Principio: **nessuna chiave, nulla incluso nell'app**. Dati e immagini si scaricano quando servono (`SourceManager` per JSON, `ResourceCache` per immagini/tile) e restano in cache su disco per l'uso offline.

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

### GTA6Help — pagine pubbliche (senza chiave) — fonte `gta6help-pages`
Verificato 4 dic 2026: robots.txt consente `/clothing/`, `/secrets/`, `/money/`, `/properties/` (disallow solo `/api/`, `/search/`, `/shop/`…). Le pagine sono HTML generato lato server; si legge **una pagina per volta, in cache 3–7 giorni**.
- `/clothing/` (1 richiesta, ~800 KB): il catalogo è serializzato nella pagina (`catalog.cards/brands/stores`): **1.467 capi, 4.258 colorazioni, 896 per Jason e 956 per Lucia**, con tipo, marca, prezzi per colore, colori (hex), negozi (127), come si ottiene (negozio/guardaroba/collezionabile). Parser: `GTA6HelpClothing`.
- `/secrets/`, `/money/`, `/properties/`: indice di articoli (titolo, **stato dichiarato dal sito: Confirmed/Reported**, sintesi, data). Si mostra l'indice e si rimanda all'articolo; nessun testo completo copiato. 26 segreti (tutti "Reported" al 4 dic), 6 guide soldi, 3 proprietà. Parser: `GTA6HelpHub`.
- **Licenza**: i termini dicono che il testo degli articoli è dell'autore e non vietano la lettura automatica; robots consente. Si usano solo dati fattuali (nome, prezzo, negozio, stato) con credito "Data: gta6help.com" e link all'originale. La fonte è spegnibile nelle Fonti.

### GTA Town — pagine Style e Garage (senza chiave) — fonte `gtatown-style`
robots.txt consente `/`. La licenza dati di GTA Town (veicoli, armi, missioni, trofei, trucchi, sfide) **non copre** queste pagine: per questo si leggono solo su richiesta, per uso personale, con credito "Source: gtatown.com" e link; i dati non sono ripubblicati.
- `/appearance/hairstyles` e `/appearance/tattoos` (1 richiesta ciascuna): **220 acconciature** (154 + 66 stili creativi), 74 colori capelli, 43 stili barba + 6 colori barba, **726 tatuaggi** in 8 zone del corpo, ognuno con per chi (Jason/Lucia), prezzo, saloni/studi. Parser: `GTATownBeauty`.
- `/garage/vehicles/<slug>` (1 pagina per veicolo aperto, cache 7 giorni): **"Where to mod it"** (officina specialista) e **"Parts and prices"** raggruppati per categoria (es. Vitello: 86 parti, $300–$6.000: paraurti, alettoni, splitter, diffusori, minigonne, cofani, tetto, scarichi, luci, livree…). Parser: `GTATownGarage.parseCatalog`.
- `/garage/builds` (1 richiesta, 3 giorni) e `/garage/builds/<id>`: **166 build di giocatori** (vernice, cerchi, parti con prezzo, officina) con credito all'autore (YouTube/Reddit). Dato di giocatori, non verificato da GTA Town.

### GTA Town — soldi, rapine, casseforti, capitoli (senza chiave) — fonte `gtatown-style`
- Pagine HTML (3–7 giorni): `/money` (16 metodi con compenso e capitolo), `/robberies` (64 punti per contea, banche con bottino, fence, operazioni illegali), `/robberies/safe-codes` (35 casseforti con codice e indizio per contea, flag "non confermato"), `/track/missables` (loot perdibili per capitolo). Parser: `GTATownStory`.
- API v1 (cache 7–30 giorni): `/guides/<argomento>` (capitoli 1–3, rapine, caveau, colpi, borse, conto, cosa comprare, dopo la storia) e `/locations/<slug>` (coordinate di una rapina/cassaforte, scaricate quando premi "Mappa" e fissate sulla mappa).
- Casseforti community (GTAVIMap via GTA6Help, 41 con codice) sono già nei luoghi `safes` della mappa.
- Lacune: 8 casseforti e 20 perdibili dei capitoli 2–5 sono nascosti dal sito come spoiler e non sono aggirati (placeholder); i capitoli 4–5 non hanno guida API: link al walkthrough.

### vice-city.app — facoltativo
Non è più necessaria: l'app è completa senza chiave. Con la chiave personale aggiunge outfit, negozi, rapine con bottino, codici, segreti con stato (vedi sotto).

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

## Foto e lingua
- **Veicoli**: foto dedicate `gtatown.com/img/pc/vehicles/<slug>-294|588.webp` (circa 2 su 3). Per gli altri la scheda condivisa (`/og/vehicle/…`) è un'immagine generica di un altro mezzo: **non si usa**, resta il riquadro con il simbolo del tipo.
- **Abbigliamento**: foto dei giocatori `gta6help.com/images/clothing/<capo>-<colore>.webp` solo per i capi che le hanno (385 su 1.467, con colore e autore); gli altri mostrano un'anteprima con simbolo e colore del capo. Le schede `/og/clothing/…` sono banner con testo e non si usano.
- **Acconciature e tatuaggi**: le fonti pubbliche non hanno foto; anteprima con simbolo e colori.
- **Italiano**: etichette strutturate (categorie e gruppi mappa, classi veicolo/arma, capitoli, zone del corpo, gradi, compensi) tradotte in `Localization/Italian.swift`; i nomi propri restano quelli del gioco. I testi lunghi (sintesi, effetti, guide, note) sono in inglese alla fonte e si traducono su richiesta con la traduzione di sistema di iOS 17.4+ (pulsante "Traduci in italiano", nessun servizio esterno).

## Lacune dichiarate
- Parti veicolo: il catalogo "Parts and prices" esiste per i veicoli modificabili che GTA Town elenca; per gli altri la scheda non ha parti e l'app lo dice. Cerchi/colori non hanno un catalogo a parte: compaiono nelle build dei giocatori.
- Trucco/cosmetici non elencati nelle fonti (solo acconciature, barba, colori, tatuaggi, capi).
- Easter egg: stato solo per gli articoli GTA6Help (tutti "Reported", nessuno "Confirmed" al 4 dic) e per i segreti vice-city.app con chiave; i punti delle mappe community non hanno stato e non sono presentati come fatti.
- Le pagine HTML possono cambiare struttura: i parser sono tolleranti (contano gli elementi scartati) e falliscono in modo esplicito senza cancellare la cache.

## Aggiornamento
`SourceManager`: 24 h minimo per dataset, ETag/If-Modified-Since → 304, retry 2× con backoff (Retry-After), mai sovrascrivere la cache con vuoto/errore, `ChangeSet` dopo il download. `ResourceCache`: max 4 richieste parallele, dedup, 404 ricordati 7 giorni, tetto 250 MB con eviction LRU. Verifica endpoint: `tests.yml` con `live=true`.
