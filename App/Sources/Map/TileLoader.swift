import Observation
import SwiftUI
import UIKit
import ViceCityKit

/// Carica i tile della mappa base su richiesta, via `ResourceCache` (disco), e li tiene in memoria con un tetto.
@MainActor @Observable
final class TileLoader {
    private(set) var images: [TileID: UIImage] = [:]
    /// Cambia a ogni tile ricevuto: le view lo leggono per ridisegnare il Canvas.
    private(set) var version = 0
    private var order: [TileID] = []
    private var pending: Set<TileID> = []
    private let cache: ResourceCache
    private let memoryLimit = 160

    init(cache: ResourceCache) { self.cache = cache }

    func request(_ tiles: [TileID]) {
        for t in tiles where images[t] == nil && !pending.contains(t) {
            pending.insert(t)
            Task { [cache] in
                let result = await cache.data(for: MapTiles.url(for: t))
                self.finish(t, data: result.data)
            }
        }
    }

    private func finish(_ t: TileID, data: Data?) {
        pending.remove(t)
        guard let data, let img = UIImage(data: data) else { return }
        images[t] = img
        order.append(t)
        if order.count > memoryLimit {
            let drop = order.prefix(order.count - memoryLimit)
            for d in drop { images[d] = nil }
            order.removeFirst(drop.count)
        }
        version &+= 1
    }
}
