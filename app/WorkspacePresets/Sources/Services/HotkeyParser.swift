import AppKit
import Carbon.HIToolbox
import KeyboardShortcuts

/// Converts the `hotkey` strings stored in presets.json, such as
/// "ctrl+opt+1" or "cmd+shift+k", into KeyboardShortcuts shortcuts.
///
/// Modifiers: cmd/command, opt/option/alt, ctrl/control, shift.
/// Keys: a–z, 0–9, f1–f12, space, return, tab, escape, left, right, up, down.
enum HotkeyParser {
    static func parse(_ string: String) -> KeyboardShortcuts.Shortcut? {
        let tokens = string
            .lowercased()
            .split(separator: "+")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard let keyToken = tokens.last, let keyCode = keyCodes[keyToken] else {
            return nil
        }

        var modifiers: NSEvent.ModifierFlags = []
        for token in tokens.dropLast() {
            guard let flag = modifierFlags[token] else { return nil }
            modifiers.insert(flag)
        }

        // A global hotkey without a modifier would swallow normal typing.
        // Function keys are the exception.
        let isFunctionKey = keyToken.hasPrefix("f") && keyToken.count > 1
        if modifiers.isEmpty && !isFunctionKey {
            return nil
        }

        return KeyboardShortcuts.Shortcut(KeyboardShortcuts.Key(rawValue: keyCode), modifiers: modifiers)
    }

    static func isValid(_ string: String) -> Bool {
        string.trimmingCharacters(in: .whitespaces).isEmpty || parse(string) != nil
    }

    /// "ctrl+opt+1" -> "⌃⌥1", for display in menus.
    static func symbols(for string: String) -> String {
        guard parse(string) != nil else { return "" }
        let tokens = string.lowercased().split(separator: "+").map { $0.trimmingCharacters(in: .whitespaces) }
        let order: [(Set<String>, String)] = [
            (["ctrl", "control"], "⌃"),
            (["opt", "option", "alt"], "⌥"),
            (["shift"], "⇧"),
            (["cmd", "command"], "⌘"),
        ]
        var result = ""
        for (names, symbol) in order where tokens.contains(where: { names.contains($0) }) {
            result += symbol
        }
        let key = tokens.last ?? ""
        return result + (key.count == 1 ? key.uppercased() : key.capitalized)
    }

    private static let modifierFlags: [String: NSEvent.ModifierFlags] = [
        "cmd": .command, "command": .command,
        "opt": .option, "option": .option, "alt": .option,
        "ctrl": .control, "control": .control,
        "shift": .shift,
    ]

    private static let keyCodes: [String: Int] = [
        "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D,
        "e": kVK_ANSI_E, "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H,
        "i": kVK_ANSI_I, "j": kVK_ANSI_J, "k": kVK_ANSI_K, "l": kVK_ANSI_L,
        "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O, "p": kVK_ANSI_P,
        "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
        "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X,
        "y": kVK_ANSI_Y, "z": kVK_ANSI_Z,
        "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
        "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7,
        "8": kVK_ANSI_8, "9": kVK_ANSI_9,
        "f1": kVK_F1, "f2": kVK_F2, "f3": kVK_F3, "f4": kVK_F4,
        "f5": kVK_F5, "f6": kVK_F6, "f7": kVK_F7, "f8": kVK_F8,
        "f9": kVK_F9, "f10": kVK_F10, "f11": kVK_F11, "f12": kVK_F12,
        "space": kVK_Space, "return": kVK_Return, "enter": kVK_Return,
        "tab": kVK_Tab, "escape": kVK_Escape, "esc": kVK_Escape,
        "left": kVK_LeftArrow, "right": kVK_RightArrow,
        "up": kVK_UpArrow, "down": kVK_DownArrow,
    ]
}
