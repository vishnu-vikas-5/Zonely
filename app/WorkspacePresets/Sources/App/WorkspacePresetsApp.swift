import SwiftUI

@main
struct WorkspacePresetsApp: App {
    @StateObject private var state = AppState.shared

    var body: some Scene {
        MenuBarExtra("Workspace Presets", systemImage: "rectangle.3.group") {
            MenuBarView()
                .environmentObject(state)
                .environmentObject(state.store)
                .environmentObject(state.runner)
        }
        .menuBarExtraStyle(.menu)
    }
}
