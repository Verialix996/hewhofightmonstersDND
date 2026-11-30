import SwiftUI

@main
struct HWFWMSheetApp: App {
    @StateObject private var store = CharacterStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            CharacterListView()
                .environmentObject(store)
        }
        .onChange(of: scenePhase) { _, phase in
            // Flush immediately when leaving the foreground (autosave is debounced).
            if phase != .active { store.save() }
        }
    }
}
