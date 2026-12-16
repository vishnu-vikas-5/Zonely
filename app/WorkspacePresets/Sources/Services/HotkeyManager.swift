import Foundation
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// The one global hotkey that opens the preset picker. Default: ⌃⌥Space.
    /// Changeable in Settings > General.
    static let openPicker = Self("openPicker", default: .init(.space, modifiers: [.control, .option]))
}

/// Registers the picker hotkey and one hotkey per preset.
///
/// Preset hotkeys come from presets.json (the `hotkey` string), so they are
/// re-applied every time the presets change. KeyboardShortcuts has no public
/// way to remove a single handler, so each name gets exactly one handler that
/// looks the preset up by ID when it fires.
@MainActor
final class HotkeyManager {
    var onOpenPicker: () -> Void = {}
    var onPreset: (Preset.ID) -> Void = { _ in }

    private var handledNames: Set<String> = []
    private var activeNames: Set<String> = []

    init() {
        KeyboardShortcuts.onKeyUp(for: .openPicker) { [weak self] in
            self?.onOpenPicker()
        }
    }

    func register(_ presets: [Preset]) {
        var newActive: Set<String> = []

        for preset in presets {
            let rawName = Self.rawName(for: preset.id)
            let name = KeyboardShortcuts.Name(rawName)
            KeyboardShortcuts.setShortcut(HotkeyParser.parse(preset.hotkey), for: name)
            newActive.insert(rawName)

            if !handledNames.contains(rawName) {
                let id = preset.id
                KeyboardShortcuts.onKeyUp(for: name) { [weak self] in
                    self?.onPreset(id)
                }
                handledNames.insert(rawName)
            }
        }

        // Presets that were deleted: clear their shortcut so it stops firing.
        for rawName in activeNames.subtracting(newActive) {
            KeyboardShortcuts.setShortcut(nil, for: KeyboardShortcuts.Name(rawName))
        }
        activeNames = newActive
    }

    private static func rawName(for id: Preset.ID) -> String {
        "preset-\(id.uuidString)"
    }
}
