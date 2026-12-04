import Foundation

/// Posizione nel mondo di gioco, in metri. x cresce verso est, y verso nord.
/// Origine (0, 0) = centro della griglia mondo 32768 x 32768 m (stesso sistema di map.gtadb.org).
/// NON sono coordinate GPS: non passarle a MapKit.
public struct GameCoordinate: Hashable, Codable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public static let worldSize: Double = 32768
    public static let halfWorld: Double = 16384

    /// Converte i pixel-mappa usati da GTA Town (`map_x`, `map_y`) in metri di gioco.
    /// Formula verificata su 1028 luoghi presenti sia in GTA Town sia in GTA6Help/gtadb:
    /// 99,5% entro 30 m, mediana 0,5 m, p90 0,7 m: lo scarto residuo è l'arrotondamento delle fonti (vedi DATA_SOURCES.md). 2 unità GTA Town = 1 m.
    public init(gtaTownMapX mapX: Double, mapY: Double) {
        self.init(x: mapX / 2 - Self.halfWorld, y: Self.halfWorld - mapY / 2)
    }

    /// Posizione normalizzata 0...1 (u da sinistra, v dall'alto) dell'intero mondo.
    public var normalized: (u: Double, v: Double) {
        ((x + Self.halfWorld) / Self.worldSize, (Self.halfWorld - y) / Self.worldSize)
    }

    public init(normalizedU u: Double, v: Double) {
        self.init(x: u * Self.worldSize - Self.halfWorld, y: Self.halfWorld - v * Self.worldSize)
    }

    public func distance(to other: GameCoordinate) -> Double {
        hypot(other.x - x, other.y - y)
    }

    /// Pixel sul livello `zoom` di uno schema di tile 256 px con 4 x 2^z tile per lato
    /// (livello 5 = 1 m/pixel), come documentato da GTA6Help.
    public func tilePixel(zoom: Int) -> (px: Double, py: Double) {
        let mpp = Self.metresPerPixel(zoom: zoom)
        return ((x + Self.halfWorld) / mpp, (Self.halfWorld - y) / mpp)
    }

    public static func metresPerPixel(zoom: Int) -> Double {
        worldSize / (4 * pow(2, Double(zoom)) * 256)
    }
}

/// Area rettangolare in coordinate di gioco (per filtrare i marker visibili).
public struct GameRect: Hashable, Sendable {
    public var minX: Double, minY: Double, maxX: Double, maxY: Double

    public init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX; self.minY = minY; self.maxX = maxX; self.maxY = maxY
    }

    public func contains(_ c: GameCoordinate) -> Bool {
        c.x >= minX && c.x <= maxX && c.y >= minY && c.y <= maxY
    }

    /// Estensione di Leonida e del mare intorno, da GTA6Help.
    public static let leonida = GameRect(minX: -10400, minY: -8200, maxX: 3200, maxY: 10400)
}
