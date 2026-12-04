import SwiftData
import SwiftUI

@main
struct ViceCityApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(VC.pink)
                .task { await store.start() }
        }
        .modelContainer(for: ProgressEntry.self)
    }
}
