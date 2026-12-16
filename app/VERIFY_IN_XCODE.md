# Check these in Xcode

This app was written on Linux without a Swift compiler, so nothing here has been
built or run. Go through this list on the first build. Most items are quick.

## Project setup

- [ ] `xcodegen generate` succeeds and the project opens. If you don't use
      XcodeGen, follow “Option B” in README.md.
- [ ] **KeyboardShortcuts** resolves (2.x). The code uses `KeyboardShortcuts.Name`,
      `Shortcut(_:modifiers:)`, `Key(rawValue:)`, `setShortcut(_:for:)`,
      `onKeyUp(for:action:)` and `Recorder(_:name:)`. If a newer major version
      renamed any of these, pin to 2.x.
- [ ] Signing: pick your Team. Hardened Runtime is on; that's fine for
      Accessibility and for running `/usr/bin/shortcuts`.
- [ ] **App Sandbox is OFF** (`Config/WorkspacePresets.entitlements`). With the
      sandbox on, window control and presets.json location both break.
- [ ] Info.plist has **LSUIElement = YES**: no Dock icon after launch.
- [ ] Deployment target is macOS 13.0 (MenuBarExtra needs 13+).
- [ ] Swift language mode 5. If Xcode switches the target to Swift 6, expect
      strict-concurrency errors around `Process.terminationHandler` and the
      KeyboardShortcuts handlers; set `SWIFT_VERSION = 5.0` again.

## Compile warnings you can expect (safe to leave)

- `onChange(of:perform:)` and `NSApp.activate(ignoringOtherApps:)` are deprecated
  on macOS 14 but still work; they are used so the app keeps running on macOS 13.
- “Conditional downcast to CoreFoundation type always succeeds” style warnings in
  `WindowManager.swift` (AX values).

## Behaviour to test

- [ ] First launch: the Accessibility prompt appears. After granting it, the
      menu no longer shows “Grant Accessibility Access…”.
- [ ] `~/Library/Application Support/WorkspacePresets/presets.json` is created
      with Coding, Study and Meetings.
- [ ] **⌃⌥Space** opens the picker. If it does nothing, another app or the
      “Select next input source” shortcut may own it: set a different one in
      Settings > General.
- [ ] In the picker, **1/2/3** run a preset, **Esc** closes it and returns focus
      to the previous app, and clicking outside closes it.
- [ ] Preset hotkeys ⌃⌥1, ⌃⌥2, ⌃⌥3 work from any app.
- [ ] Windows land in the right place on a single screen, then with an external
      display (presets follow the mouse pointer's screen). The y-axis flip
      between AppKit and Accessibility coordinates is in `WindowManager.axRect`.
- [ ] Apps that take long to open (Xcode, Zoom) still get arranged; the wait is
      10 seconds per app (`WindowManager.place(timeout:)`).
- [ ] A window in native full screen is taken out of it before moving.
- [ ] Missing apps (e.g. no Zoom) fall back to the next bundle ID, and a preset
      with nothing installed shows an alert instead of failing silently.
- [ ] Focus: with no “Focus Work” Shortcut, running Coding shows an alert naming
      the missing Shortcut. After creating it (README), the Focus turns on.
      macOS may ask once for permission to run shortcuts.
- [ ] Settings window: add a preset (+), rename it, add apps with “Add App…”,
      change layouts, delete an app row, delete a preset (–). Each change is
      written to presets.json immediately.
- [ ] Deleting the last app row while typing in it: SwiftUI's binding `ForEach`
      can crash on deletion in some macOS versions. If you see an index out of
      range crash, switch `AppRow` to take the app by ID instead of a binding.
- [ ] A preset hotkey typed in Settings works without restarting, and a deleted
      preset's hotkey stops working.
- [ ] Light and dark mode both look right in the picker and Settings.

## Known limits

- Only each app's main window is arranged, not every window it has.
- Focus can only be switched through Shortcuts (no public API).
- Accessibility access is tied to the code signature: after re-signing with a
  different identity, re-add the app in System Settings > Accessibility.
