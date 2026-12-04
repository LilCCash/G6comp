import SwiftData
import SwiftUI

/// Progressi personali, solo in locale (SwiftData). La chiave è "<tipo>:<id>", es. "vehicle:bravado-buffalo-07".
/// Aprire una scheda NON la segna come completata: serve un'azione esplicita.
@Model
final class ProgressEntry {
    @Attribute(.unique) var key: String
    var favorite = false
    var done = false
    var owned = false
    var note = ""
    var doneAt: Date?
    var updatedAt = Date()

    init(key: String) { self.key = key }
}

struct ProgressControls: View {
    let key: String
    var doneLabel = "Trovato"
    var showOwned = false

    @Environment(\.modelContext) private var context
    @Query private var entries: [ProgressEntry]

    init(key: String, doneLabel: String = "Trovato", showOwned: Bool = false) {
        self.key = key
        self.doneLabel = doneLabel
        self.showOwned = showOwned
        _entries = Query(filter: #Predicate<ProgressEntry> { $0.key == key })
    }

    private var entry: ProgressEntry? { entries.first }

    private func update(_ change: (ProgressEntry) -> Void) {
        let e: ProgressEntry
        if let existing = entry { e = existing } else { e = ProgressEntry(key: key); context.insert(e) }
        change(e)
        e.updatedAt = Date()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                toggle("Preferito", system: "star", on: entry?.favorite ?? false, tint: VC.orange) { e in e.favorite.toggle() }
                toggle(doneLabel, system: "checkmark.circle", on: entry?.done ?? false, tint: VC.turquoise) { e in
                    e.done.toggle(); e.doneAt = e.done ? Date() : nil
                }
                if showOwned {
                    toggle("Posseduto", system: "key", on: entry?.owned ?? false, tint: VC.pink) { e in e.owned.toggle() }
                }
            }
            TextField("Nota personale", text: Binding(get: { entry?.note ?? "" }, set: { v in update { $0.note = v } }), axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)
        }
    }

    private func toggle(_ title: String, system: String, on: Bool, tint: Color, action: @escaping (ProgressEntry) -> Void) -> some View {
        Button { update(action) } label: {
            Label(title, systemImage: on ? system + ".fill" : system)
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(on ? tint.opacity(0.25) : VC.anthracite, in: Capsule())
                .foregroundStyle(on ? tint : .secondary)
        }
        .buttonStyle(.plain)
    }
}
