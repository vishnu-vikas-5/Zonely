import AppKit
import Combine
import SwiftUI

/// Owns the long-lived objects and wires hotkeys, picker, runner and
/// settings window together. Created once at launch.
@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    let store = PresetStore()
    let runner = PresetRunner()

    private let hotkeys = HotkeyManager()
    private let picker = PickerPanelController()
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    private init() {
        hotkeys.onOpenPicker = { [weak self] in
            self?.togglePicker()
        }
        hotkeys.onPreset = { [weak self] id in
            guard let self, let preset = self.store.presets.first(where: { $0.id == id }) else { return }
            self.run(preset)
        }

        // Re-register preset hotkeys whenever presets change (fires once now).
        store.$presets
            .sink { [weak self] presets in
                self?.hotkeys.register(presets)
            }
            .store(in: &cancellables)

        // Ask for Accessibility once on first launch.
        if !AccessibilityPermission.isTrusted {
            AccessibilityPermission.requestIfNeeded()
        }
    }

    // MARK: - Actions

    func run(_ preset: Preset) {
        Task { await runner.run(preset) }
    }

    func togglePicker() {
        picker.toggle(presets: store.presets) { [weak self] preset in
            self?.run(preset)
        }
    }

    func turnOffFocus() {
        Task { await runner.turnOffFocus() }
    }

    func testFocus(_ focusMode: String) async {
        do {
            try await FocusModeController.turnOn(focusMode)
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
    }

    /// Opens (or brings forward) the settings window. Built with AppKit
    /// rather than a SwiftUI `Settings`/`Window` scene because opening those
    /// from a menu bar-only app differs between macOS 13, 14 and 15.
    func openSettings() {
        if settingsWindow == nil {
            let root = SettingsView()
                .environmentObject(self)
                .environmentObject(store)
                .environmentObject(runner)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 820, height: 560),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Workspace Presets Settings"
            window.contentViewController = NSHostingController(rootView: root)
            window.setContentSize(NSSize(width: 820, height: 560))
            window.isReleasedWhenClosed = false
            window.center()
            window.setFrameAutosaveName("WorkspacePresetsSettings")
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
