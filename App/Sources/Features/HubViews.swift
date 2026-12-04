import SwiftUI
import ViceCityKit

struct HubListView: View {
    @Environment(AppStore.self) private var store
    let section: String
    private static let titles = ["secrets": "Easter egg e segreti", "money": "Soldi e rapine", "properties": "Proprietà e garage"]

    var body: some View {
        List {
            ForEach(store.hub[section] ?? []) { a in
                NavigationLink(value: Route.article(a.id)) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(section == "secrets" && !store.showSpoilers ? "Segreto nascosto (spoiler)" : a.title)
                        Text(a.statusTitle).font(.caption).foregroundStyle(a.status == "Confirmed" ? VC.turquoise : VC.orange)
                    }
                }
            }
            Section { EmptyView() } footer: { Text("Indice da gta6help.com: titolo e stato dichiarato dal sito; l'articolo si apre sul sito originale.") }
        }
        .overlay { if (store.hub[section] ?? []).isEmpty { MissingData("L'indice si scarica al primo avvio con rete e poi resta in cache.") } }
        .navigationTitle(Self.titles[section] ?? section.capitalized)
        .vcScreen()
    }
}

struct HubArticleView: View {
    @Environment(AppStore.self) private var store
    let id: String

    var body: some View {
        if let a = store.hub.values.joined().first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SpoilerGate(isSpoiler: a.section == "secrets") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(a.statusTitle).font(.footnote.weight(.bold)).foregroundStyle(a.status == "Confirmed" ? VC.turquoise : VC.orange)
                            if let s = a.summary { TranslatableText(text: s, font: .body) }
                            if let d = a.date { Text("Pubblicato: \(d)").font(.caption).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).panel()
                    }
                    if let u = a.url {
                        Link(destination: u) { Label("Leggi l'articolo su gta6help.com", systemImage: "arrow.up.right.square") }
                            .buttonStyle(.bordered).tint(VC.pink)
                    }
                    ProgressControls(key: "article:\(a.id)", doneLabel: "Verificato da me").panel(glow: VC.turquoise)
                    Text("Data: gta6help.com. \"Riportato\" significa segnalato da testate o giocatori, non confermato da Rockstar.").font(.caption2).foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle(a.title).navigationBarTitleDisplayMode(.inline).vcScreen()
        } else { MissingView() }
    }
}
