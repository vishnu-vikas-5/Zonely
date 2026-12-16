import Foundation

/// The presets written to presets.json on first launch.
/// Focus names match built-in macOS Focus modes (Work, Reading, Do Not Disturb)
/// so they work without creating custom Focus modes first.
enum DefaultPresets {
    // Bundle identifiers used below.
    static let vsCode = "com.microsoft.VSCode"
    static let xcode = "com.apple.dt.Xcode"
    static let terminal = "com.apple.Terminal"
    static let safari = "com.apple.Safari"
    static let chrome = "com.google.Chrome"
    static let notes = "com.apple.Notes"
    static let zoom = "us.zoom.xos"

    static var all: [Preset] {
        [
            Preset(
                name: "Coding",
                hotkey: "ctrl+opt+1",
                apps: [
                    // Browser behind everything, editor and terminal on top.
                    PresetApp(bundleID: safari, layout: .fullScreen, fallbackBundleIDs: [chrome]),
                    PresetApp(bundleID: vsCode, layout: .leftTwoThirds, fallbackBundleIDs: [xcode]),
                    PresetApp(bundleID: terminal, layout: .rightThird),
                ],
                focusMode: "Work"
            ),
            Preset(
                name: "Study",
                hotkey: "ctrl+opt+2",
                apps: [
                    PresetApp(bundleID: notes, layout: .leftThird),
                    PresetApp(bundleID: safari, layout: .rightTwoThirds, fallbackBundleIDs: [chrome]),
                ],
                focusMode: "Reading"
            ),
            Preset(
                name: "Meetings",
                hotkey: "ctrl+opt+3",
                apps: [
                    // Zoom if installed, otherwise a browser for Google Meet.
                    PresetApp(bundleID: zoom, layout: .leftTwoThirds, fallbackBundleIDs: [safari, chrome]),
                    PresetApp(bundleID: notes, layout: .rightThird),
                ],
                focusMode: "Do Not Disturb"
            ),
        ]
    }
}
