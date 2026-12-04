# BUILD_AND_TESTS.md

Versioni: Swift 6.0 (tools 6.0), Xcode ≥ 16 (runner `macos-15`, `setup-xcode latest-stable`), iOS 17.0+, XcodeGen (brew). Nessuna dipendenza SPM remota.

## Locale (macOS)
```
swift test                       # nucleo, ~1 s
brew install xcodegen && xcodegen generate
open ViceCityCompanion.xcodeproj # poi Run su iPhone/simulatore
```
## Linux (sessioni cloud)
Toolchain: `https://download.swift.org/swift-6.0.3-release/ubuntu2404/swift-6.0.3-RELEASE/swift-6.0.3-RELEASE-ubuntu24.04.tar.gz` (~780 MB), poi `PATH=<estratto>/usr/bin:$PATH swift test`. L'app SwiftUI **non** compila su Linux: solo `swiftc -parse` per controllo sintattico.

## Workflow
- `.github/workflows/tests.yml` — push (path filter) e manuale. Job `kit` (Linux, container `swift:6.0-noble`, cache `.build`) → `app-compile` (macOS, XcodeGen + `xcodebuild build` per Simulator, senza firma) → `ui-tests` (`xcodebuild test`, target `ViceCityCompanionUITests`). Input manuale `live=true`: controlla endpoint e schemi reali delle fonti. Log caricati solo in caso di errore.
- `.github/workflows/build-ipa.yml` — push su `main` (path filter) e manuale (**workflow_dispatch richiede il file sul branch predefinito `main`**). Artifact `ViceCityCompanion-ipa` (14 giorni).
  - Secrets assenti → `ViceCityCompanion-unsigned.ipa` (da firmare con Sideloadly/AltStore; non installabile così com'è).
  - Secrets presenti → IPA firmato `ViceCityCompanion-signed.ipa`.
- Concurrency per ref con cancellazione delle esecuzioni obsolete.

## Secrets / Variables richiesti per l'IPA firmato (solo nomi, mai valori)
`IOS_CERT_P12_BASE64` (certificato .p12 in base64), `IOS_CERT_PASSWORD`, `IOS_PROVISION_PROFILE_BASE64` (.mobileprovision in base64), `IOS_TEAM_ID`. Variable opzionale `IOS_EXPORT_METHOD` (`ad-hoc` default | `development` | `app-store-connect`). Il profilo deve riferirsi al bundle id `app.vicecity.companion` (modificabile in `project.yml` e nel workflow `BUNDLE_ID`) e contenere l'UDID dell'iPhone (ad-hoc/development). Account Apple Developer necessario per installare un IPA firmato.

## Stato verifiche (2026-12-04)
- `swift test` su Linux (Swift 6.0.3): 52/52 passati (parser HTML su fixture reali, test di carico).
- `tests.yml`: `kit` e `app-compile` verdi (commit `9e6bee8`). Job `ui-tests` (XCUITest su Simulator, 3 test di navigazione) aggiunto: vedere l'esito in Actions.
- `build-ipa.yml`: mai eseguito (richiede il file su `main`).
- Se `app-compile` resta senza step e viene annullato dopo 15 min, il runner macOS non è stato assegnato: rilanciare con `rerun-failed-jobs`.

## Problemi noti / da non ripetere
- `#expect(try …)` non compila se il test non è `throws`: usare `try?`.
- Il confronto con gtadb ha scarto fino a ~1,6 m (arrotondamenti): tolleranza test 2 m.
- `git clone` di un repo vuoto è ok; push richiede la Claude GitHub App installata sulla repo.
