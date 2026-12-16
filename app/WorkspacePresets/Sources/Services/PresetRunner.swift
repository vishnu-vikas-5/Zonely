import AppKit

/// Applies a preset: Focus mode, then apps, then window layout.
@MainActor
final class PresetRunner: ObservableObject {
    @Published private(set) var isRunning = false
    /// Short status shown in the menu, e.g. "Coding is ready".
    @Published private(set) var lastStatus: String?

    func run(_ preset: Preset) async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }

        var problems: [String] = []

        let canArrange = AccessibilityPermission.isTrusted
        if !canArrange {
            AccessibilityPermission.requestIfNeeded()
            problems.append(WindowManager.PlacementError.notTrusted.localizedDescription)
        }

        // 1. Focus first, so launching apps doesn't trigger notifications.
        if !preset.focusMode.trimmingCharacters(in: .whitespaces).isEmpty {
            do {
                try await FocusModeController.turnOn(preset.focusMode)
            } catch {
                problems.append(error.localizedDescription)
            }
        }

        // 2. Launch every app.
        var launched: [(app: NSRunningApplication, layout: WindowLayout)] = []
        for entry in preset.apps {
            guard let resolved = AppLauncher.resolve(entry.candidateBundleIDs) else {
                problems.append("\(entry.bundleID) isn't installed.")
                continue
            }
            do {
                let running = try await AppLauncher.launch(resolved)
                launched.append((running, entry.layout))
            } catch {
                problems.append("Couldn't open \(AppLauncher.displayName(for: resolved.bundleID)): \(error.localizedDescription)")
            }
        }

        // 3. Arrange windows, in preset order, so later apps end up on top.
        if canArrange {
            for item in launched {
                do {
                    try await WindowManager.place(item.app, layout: item.layout)
                } catch {
                    problems.append(error.localizedDescription)
                }
            }
            for item in launched {
                item.app.activate(options: [])
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
        }

        if problems.isEmpty {
            lastStatus = "\(preset.name) is ready"
        } else {
            lastStatus = "\(preset.name) finished with \(problems.count) problem\(problems.count == 1 ? "" : "s")"
            showProblems(problems, presetName: preset.name)
        }
    }

    func turnOffFocus() async {
        do {
            try await FocusModeController.turnOff()
            lastStatus = "Focus is off"
        } catch {
            showProblems([error.localizedDescription], presetName: nil)
        }
    }

    private func showProblems(_ problems: [String], presetName: String?) {
        NSLog("WorkspacePresets: \(problems.joined(separator: " | "))")
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = presetName.map { "\($0) didn't fully apply" } ?? "Something went wrong"
        alert.informativeText = problems.map { "• \($0)" }.joined(separator: "\n")
        alert.addButton(withTitle: "OK")
        if problems.contains(WindowManager.PlacementError.notTrusted.localizedDescription) {
            alert.addButton(withTitle: "Open Accessibility Settings")
        }
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertSecondButtonReturn {
            AccessibilityPermission.openSystemSettings()
        }
    }
}
