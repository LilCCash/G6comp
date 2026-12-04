# AGENTS.md — Vice City Companion (GTA VI companion iOS, uso privato)

App iOS SwiftUI per consultare dati GTA VI. Progetto fan-made, non ufficiale. Lavorare **solo** in questa repo (`LilCCash/G6comp`).

## Prima di ogni sessione
Leggi `PROJECT_STATUS.md` (stato e prossimo task), poi solo i file che servono. Aggiorna i documenti solo se cambia qualcosa.

## Regole permanenti
- Swift 6, SwiftUI, MVVM leggero (`AppStore` @Observable), SwiftData solo per i progressi. Nessuna dipendenza esterna senza motivo.
- Logica Foundation-only in `Sources/ViceCityKit` (testabile su Linux). UI in `App/Sources`. Mai logica di rete/parsing nelle view.
- Tutta la rete passa da `SourceManager` (cache, ETag, intervallo minimo, retry). Mai richieste dirette dalle view.
- **Mai inventare** endpoint, campi, prezzi, modifiche, coordinate, chiavi. Solo fonti verificate (`DATA_SOURCES.md`). Dato assente → "N/D" o stato vuoto dichiarato.
- Le coordinate di gioco sono **metri**, non GPS: mai passarle a MapKit.
- Rispetta licenze: credito GTA Town (`Source: gtatown.com`, link `url` per record), no rivendita/dataset/training AI. Non aggirare CAPTCHA, auth, anti-bot.
- Spoiler: rispetta il flag `spoiler`; note di casseforti/easter egg coperte per default.
- Un elemento è "completato" solo per azione esplicita dell'utente.
- Non committare segreti, chiavi API, `.p12`, profili. Secrets solo come nomi (vedi `BUILD_AND_TESTS.md`).
- Git: lavora sul branch assegnato; niente force-push/reset distruttivi; niente PR se non richiesta.
- Modifiche minime e mirate; niente refactoring non necessari; niente codice morto.

## Verifica
`swift test` (Linux/macOS) per il nucleo; la compilazione dell'app avviene in CI su macOS (`tests.yml`). Non dichiarare "funziona" ciò che non è stato eseguito.
Toolchain Linux per sessioni cloud: `download.swift.org/swift-6.0.3-release/ubuntu2404/...` (vedi `BUILD_AND_TESTS.md`).

## Report finale di un task (max 10–15 righe)
Cosa fatto · file modificati · test eseguiti/risultati · problemi residui · prossimo task.
