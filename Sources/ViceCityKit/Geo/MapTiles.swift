import Foundation

public struct TileID: Hashable, Sendable {
    public var z: Int
    public var x: Int
    public var y: Int   // dall'alto
    public init(z: Int, x: Int, y: Int) { self.z = z; self.x = x; self.y = y }
}

/// Schema di tile 256 px con 4 x 2^z tile per lato (livello 5 = 1 m/px), lo stesso di gtadb/GTA6Help.
/// Le immagini si ottengono dall'API documentata `api.gtadb.org/staticmap` (centro in metri di gioco,
/// dimensione in pixel, `scale` = pixel per metro, ammesso 0,001...1,0): niente hotlink ai tile grezzi,
/// che rispondono 403. Mappa di gtadb.org: "pubblico dominio salvo diversa indicazione" (faq.gtadb.org).
public enum MapTiles {
    public static let tileSize = 256
    public static let minZoom = 0
    public static let maxZoom = 5          // scale 1,0 px/m: limite dell'API
    public static let attribution = "Map: gtadb.org"

    public static func tilesPerSide(z: Int) -> Int { 4 * (1 << z) }

    /// Livello adatto a `pixelsPerMetre` (pixel schermo per metro): il più basso con risoluzione sufficiente.
    public static func zoom(forPixelsPerMetre s: Double) -> Int {
        guard s > 0 else { return minZoom }
        let z = Int(ceil(log2(32 * s)))   // mpp(z) = 32 / 2^z  <=  1 / s
        return min(max(z, minZoom), maxZoom)
    }

    public static func bounds(of t: TileID) -> GameRect {
        let span = Double(tileSize) * GameCoordinate.metresPerPixel(zoom: t.z)
        let minX = Double(t.x) * span - GameCoordinate.halfWorld
        let maxY = GameCoordinate.halfWorld - Double(t.y) * span
        return GameRect(minX: minX, minY: maxY - span, maxX: minX + span, maxY: maxY)
    }

    /// Tile che coprono `rect` al livello `z`, limitati al mondo e all'area di Leonida (con margine).
    public static func tiles(covering rect: GameRect, z: Int, limit: GameRect = .leonida.expanded(by: 600)) -> [TileID] {
        let n = tilesPerSide(z: z)
        let span = Double(tileSize) * GameCoordinate.metresPerPixel(zoom: z)
        let clipped = GameRect(minX: max(rect.minX, limit.minX), minY: max(rect.minY, limit.minY),
                               maxX: min(rect.maxX, limit.maxX), maxY: min(rect.maxY, limit.maxY))
        guard clipped.minX < clipped.maxX, clipped.minY < clipped.maxY else { return [] }
        let x0 = max(Int(floor((clipped.minX + GameCoordinate.halfWorld) / span)), 0)
        let x1 = min(Int(floor((clipped.maxX + GameCoordinate.halfWorld) / span)), n - 1)
        let y0 = max(Int(floor((GameCoordinate.halfWorld - clipped.maxY) / span)), 0)
        let y1 = min(Int(floor((GameCoordinate.halfWorld - clipped.minY) / span)), n - 1)
        guard x0 <= x1, y0 <= y1 else { return [] }
        return (y0...y1).flatMap { y in (x0...x1).map { TileID(z: z, x: $0, y: y) } }
    }

    public static func url(for t: TileID) -> URL {
        let b = bounds(of: t)
        let cx = (b.minX + b.maxX) / 2, cy = (b.minY + b.maxY) / 2
        let scale = 1 / GameCoordinate.metresPerPixel(zoom: t.z)
        var c = URLComponents(string: "https://api.gtadb.org/staticmap")!
        c.queryItems = [
            .init(name: "gta", value: "6"),
            .init(name: "x", value: String(format: "%g", cx)),
            .init(name: "y", value: String(format: "%g", cy)),
            .init(name: "w", value: String(tileSize)),
            .init(name: "h", value: String(tileSize)),
            .init(name: "scale", value: String(format: "%g", scale))
        ]
        return c.url!
    }
}

public extension GameRect {
    func expanded(by m: Double) -> GameRect {
        GameRect(minX: minX - m, minY: minY - m, maxX: maxX + m, maxY: maxY + m)
    }
}
