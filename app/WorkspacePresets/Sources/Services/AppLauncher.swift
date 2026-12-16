import AppKit

/// Finds and launches the apps in a preset.
@MainActor
enum AppLauncher {
    struct ResolvedApp {
        let bundleID: String
        let url: URL
    }

    /// Picks the first candidate that is already running, otherwise the first
    /// one that is installed. Returns nil if none is installed.
    static func resolve(_ candidates: [String]) -> ResolvedApp? {
        let workspace = NSWorkspace.shared
        for id in candidates where !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty {
            if let url = workspace.urlForApplication(withBundleIdentifier: id) {
                return ResolvedApp(bundleID: id, url: url)
            }
        }
        for id in candidates {
            if let url = workspace.urlForApplication(withBundleIdentifier: id) {
                return ResolvedApp(bundleID: id, url: url)
            }
        }
        return nil
    }

    /// Launches the app (or reuses the running instance) and returns it.
    static func launch(_ app: ResolvedApp) async throws -> NSRunningApplication {
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).first {
            running.unhide()
            return running
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        return try await NSWorkspace.shared.openApplication(at: app.url, configuration: configuration)
    }

    /// Display name for a bundle ID, e.g. "Terminal". Falls back to the ID.
    static func displayName(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            return bundleID
        }
        return FileManager.default.displayName(atPath: url.path)
            .replacingOccurrences(of: ".app", with: "")
    }

    static func icon(for bundleID: String) -> NSImage? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            return nil
        }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    static func isInstalled(_ bundleID: String) -> Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) != nil
    }
}
