import SwiftUI
import UIKit

/// Immagine scaricata su richiesta (prima URL disponibile), salvata in cache su disco e riusata offline.
struct CachedImage: View {
    @Environment(AppStore.self) private var store
    let urls: [URL]
    var contentMode: ContentMode = .fit
    @State private var image: UIImage?
    @State private var finished = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: contentMode)
            } else if finished {
                Image(systemName: "photo").font(.title).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 80)
            }
        }
        .task(id: urls) {
            image = nil; finished = false
            if let r = await store.images.firstAvailable(urls) { image = UIImage(data: r.data) }
            finished = true
        }
    }
}
