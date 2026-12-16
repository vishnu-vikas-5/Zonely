import Foundation

/// Turns macOS Focus modes on and off.
///
/// macOS has no public API for Focus, so Workspace Presets runs a Shortcut
/// from the Shortcuts app with `/usr/bin/shortcuts run "<name>"`.
/// For a preset whose focusMode is "Work", create a Shortcut named
/// "Focus Work" that contains the action "Set Focus: Work, Turn On, Until
/// Turned Off". A Shortcut named "Focus Off" is used by "Turn Off Focus".
enum FocusModeController {
    static let shortcutPrefix = "Focus "
    static let offShortcutName = "Focus Off"

    enum FocusError: LocalizedError {
        case shortcutFailed(name: String, details: String)

        var errorDescription: String? {
            switch self {
            case let .shortcutFailed(name, details):
                let suffix = details.isEmpty ? "" : " (\(details))"
                return "Couldn't run the Shortcut “\(name)”. Create it in the Shortcuts app to switch Focus\(suffix)."
            }
        }
    }

    static func shortcutName(for focusMode: String) -> String {
        shortcutPrefix + focusMode.trimmingCharacters(in: .whitespaces)
    }

    static func turnOn(_ focusMode: String) async throws {
        try await runShortcut(named: shortcutName(for: focusMode))
    }

    static func turnOff() async throws {
        try await runShortcut(named: offShortcutName)
    }

    /// Runs a Shortcut by name and waits for it to finish.
    static func runShortcut(named name: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = ["run", name]
            let errorPipe = Pipe()
            process.standardError = errorPipe
            process.standardOutput = FileHandle.nullDevice

            process.terminationHandler = { finished in
                let data = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let details = String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if finished.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: FocusError.shortcutFailed(name: name, details: details))
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: FocusError.shortcutFailed(name: name, details: error.localizedDescription))
            }
        }
    }
}
