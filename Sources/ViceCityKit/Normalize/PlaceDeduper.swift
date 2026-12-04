import Foundation

/// Unisce luoghi duplicati provenienti da fonti diverse.
/// Regole: stesso nome normalizzato, distanza <= `radius` metri e nessuna fonte in comune
/// (due punti vicini della stessa fonte restano distinti: possono essere oggetti diversi).
/// Il record con trust più alto resta principale; i dati meno affidabili non lo sovrascrivono,
/// ma le loro fonti vengono aggiunte alla provenienza.
public enum PlaceDeduper {
    private struct Cell: Hashable { var cx: Int; var cy: Int }

    public static func merge(_ places: [MapPlace], radius: Double = 10) -> [MapPlace] {
        let cellSize = max(radius, 1)
        // ordinamento stabile per trust decrescente: il primo di un gruppo è il principale
        let ordered = places.enumerated()
            .sorted { ($0.element.trust, -$0.offset) > ($1.element.trust, -$1.offset) }
            .map(\.element)

        var result: [MapPlace] = []
        var grid: [Cell: [Int]] = [:]

        func cell(_ c: GameCoordinate) -> Cell {
            Cell(cx: Int((c.x / cellSize).rounded(.down)), cy: Int((c.y / cellSize).rounded(.down)))
        }

        for place in ordered {
            let name = place.normalizedName
            let c = cell(place.coordinate)
            var match: Int?
            search: for dx in -1...1 {
                for dy in -1...1 {
                    for idx in grid[Cell(cx: c.cx + dx, cy: c.cy + dy)] ?? [] {
                        let other = result[idx]
                        guard other.normalizedName == name,
                              other.coordinate.distance(to: place.coordinate) <= radius,
                              Set(other.provenance.map(\.sourceID)).isDisjoint(with: place.provenance.map(\.sourceID))
                        else { continue }
                        match = idx
                        break search
                    }
                }
            }
            if let idx = match {
                result[idx].provenance.append(contentsOf: place.provenance.filter { !result[idx].provenance.contains($0) })
                if result[idx].note == nil { result[idx].note = place.note }
                if result[idx].area == nil { result[idx].area = place.area }
            } else {
                grid[c, default: []].append(result.count)
                result.append(place)
            }
        }
        return result
    }
}

/// Differenze tra due versioni di un dataset (aggiornamento differenziale lato app).
public struct ChangeSet<ID: Hashable & Sendable>: Sendable {
    public var added: [ID]
    public var removed: [ID]
    public var changed: [ID]
    public var isEmpty: Bool { added.isEmpty && removed.isEmpty && changed.isEmpty }

    public static func compute<T: Identifiable & Equatable>(old: [T], new: [T]) -> ChangeSet<T.ID> where T.ID == ID {
        let oldByID = Dictionary(old.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let newByID = Dictionary(new.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        return ChangeSet(
            added: newByID.keys.filter { oldByID[$0] == nil },
            removed: oldByID.keys.filter { newByID[$0] == nil },
            changed: newByID.compactMap { id, v in oldByID[id].flatMap { $0 != v ? id : nil } })
    }
}
