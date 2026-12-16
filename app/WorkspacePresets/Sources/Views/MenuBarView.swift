import SwiftUI

/// The menu shown when clicking the menu bar icon.
struct MenuBarView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var store: PresetStore
    @EnvironmentObject private var runner: PresetRunner

    var body: some View {
        ForEach(store.presets) { preset in
            Button {
                state.run(preset)
            } label: {
                let hint = HotkeyParser.symbols(for: preset.hotkey)
                Text(hint.isEmpty ? preset.name : "\(preset.name)    \(hint)")
            }
            .disabled(runner.isRunning)
        }

        Divider()

        Button("Open Picker") { state.togglePicker() }
        Button("Turn Off Focus") { state.turnOffFocus() }

        if let status = runner.lastStatus {
            Divider()
            Text(status)
        }

        if !AccessibilityPermission.isTrusted {
            Divider()
            Button("Grant Accessibility Access…") {
                AccessibilityPermission.requestIfNeeded()
                AccessibilityPermission.openSystemSettings()
            }
        }

        Divider()

        Button("Settings…") { state.openSettings() }
            .keyboardShortcut(",")
        Button("Quit Workspace Presets") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
