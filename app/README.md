# Workspace Presets — macOS app

A menu bar app (Swift, SwiftUI, macOS 13 Ventura or later). One global hotkey
opens a preset picker; choosing a preset launches its apps, arranges their
windows and turns on the matching Focus mode.

> This code was written without access to a Mac, so it has never been
> compiled. Read [VERIFY_IN_XCODE.md](VERIFY_IN_XCODE.md) before the first build.

## What's inside

```
app/
├── project.yml                      XcodeGen spec (generates the .xcodeproj)
├── Config/
│   ├── Info.plist                   LSUIElement = YES (menu bar only, no Dock icon)
│   └── WorkspacePresets.entitlements App Sandbox OFF (needed for Accessibility)
└── WorkspacePresets/Sources/
    ├── App/          WorkspacePresetsApp (MenuBarExtra), AppState
    ├── Models/       Preset, PresetApp, WindowLayout, DefaultPresets
    ├── Store/        PresetStore (reads/writes presets.json)
    ├── Services/     AppLauncher, WindowManager (AXUIElement), FocusModeController,
    │                 HotkeyManager + HotkeyParser (KeyboardShortcuts), PresetRunner
    └── Views/        MenuBarView, PresetPickerView + PickerPanelController,
                      SettingsView, PresetEditorView
```

## Build in Xcode

You need Xcode 15 or later on macOS 13 or later.

### Option A: generate the project with XcodeGen (recommended)

```sh
brew install xcodegen
cd app
xcodegen generate
open WorkspacePresets.xcodeproj
```

Then in Xcode:

1. Select the **WorkspacePresets** target > **Signing & Capabilities** and pick your
   Team (a free Personal Team works for running locally).
2. Wait for **KeyboardShortcuts** to finish resolving (File > Packages > Resolve
   Package Versions if it doesn't start).
3. Press **⌘R**. A ▦ icon appears in the menu bar; there is no Dock icon.

### Option B: create the project by hand

1. Xcode > File > New > Project > **macOS > App**. Product Name
   `Workspace Presets`, Interface **SwiftUI**, Language **Swift**. Save it inside `app/`.
2. Delete the generated `ContentView.swift` and the generated `…App.swift`.
3. Drag the `WorkspacePresets/Sources` folder into the project
   (“Create groups”, target ticked).
4. File > Add Package Dependencies… >
   `https://github.com/sindresorhus/KeyboardShortcuts`, up to next major from 2.0.0.
5. Target > **General**: Minimum Deployments **macOS 13.0**.
6. Target > **Build Settings**:
   - `Info.plist File` = `Config/Info.plist`, `Generate Info.plist File` = **No**
     (or keep the generated one and add **Application is agent (UIElement) = YES**).
   - `Code Signing Entitlements` = `Config/WorkspacePresets.entitlements`.
7. Target > **Signing & Capabilities**: remove **App Sandbox** if Xcode added it.
8. ⌘R.

## Permissions

| Permission | Why | Where |
| --- | --- | --- |
| **Accessibility** | Moving and resizing other apps' windows (AXUIElement) | System Settings > Privacy & Security > Accessibility |
| **Automation / Shortcuts** (asked by macOS the first time) | Running the Focus Shortcuts with `/usr/bin/shortcuts` | Accept the prompt |

The app asks for Accessibility on first launch and shows a **Grant Accessibility
Access…** item in its menu until it has it. Settings > General shows the status.

Every new build signed with a different identity counts as a new app to macOS.
If windows stop moving after a rebuild, remove **Workspace Presets** from the
Accessibility list with **–**, then add it again (or toggle it off and on).

## Focus modes via Shortcuts

macOS has no public API to switch Focus, so each preset runs a Shortcut named
**`Focus <focusMode>`**. The default presets use built-in Focus modes:

| Preset | focusMode | Shortcut to create |
| --- | --- | --- |
| Coding | `Work` | **Focus Work** |
| Study | `Reading` | **Focus Reading** |
| Meetings | `Do Not Disturb` | **Focus Do Not Disturb** |
| (menu: Turn Off Focus) | — | **Focus Off** |

Create each one once:

1. Open **Shortcuts** and press **+** to make a new shortcut.
2. Name it exactly as in the table, e.g. `Focus Work`.
3. Add the action **Set Focus**. Set it to **Turn Work On**, **Until Turned Off**.
   (For `Focus Off`, use **Set Focus > Turn Do Not Disturb Off**; turning any
   Focus off ends the active one.)
4. Back in Workspace Presets, open Settings > Presets, pick a preset and press
   **Test** next to the Focus field. macOS may ask whether Workspace Presets may
   run shortcuts; allow it.

If the Focus you want isn't listed in **Set Focus**, create it first in System
Settings > Focus. To skip Focus for a preset, leave its Focus field empty.

**Optional, the other way round:** in Shortcuts > Automation you can add a
personal automation “When Work Focus turns on” that runs further actions
(open a URL, set a playlist). That runs after the preset turns the Focus on.

## Using it

- **⌃⌥Space** (change it in Settings > General) opens the picker. Press **1–9**
  or click a preset; **Esc** closes it.
- Each preset can have its own hotkey. Defaults: Coding ⌃⌥1, Study ⌃⌥2, Meetings ⌃⌥3.
- Windows are placed on the screen that holds the mouse pointer.
- Apps are arranged in list order, so the last app in a preset ends up on top.

## presets.json

Stored at `~/Library/Application Support/WorkspacePresets/presets.json`. It is
created with the three defaults on first launch, and rewritten whenever you edit
presets in Settings. You can also edit it by hand and press **Reload** in
Settings > General. If the file can't be parsed the app leaves it untouched and
shows the error there.

```json
[
  {
    "id": "6F1C1A55-6A1B-4C34-9A4B-2B8E0C1D7E01",
    "name": "Coding",
    "hotkey": "ctrl+opt+1",
    "focusMode": "Work",
    "apps": [
      { "bundleID": "com.apple.Safari", "layout": "fullScreen", "fallbackBundleIDs": ["com.google.Chrome"] },
      { "bundleID": "com.microsoft.VSCode", "layout": "leftTwoThirds", "fallbackBundleIDs": ["com.apple.dt.Xcode"] },
      { "bundleID": "com.apple.Terminal", "layout": "rightThird" }
    ]
  }
]
```

| Field | Required | Notes |
| --- | --- | --- |
| `name` | yes | Shown in the menu and picker. |
| `hotkey` | no | `ctrl`/`opt`/`shift`/`cmd` + a key (`a`–`z`, `0`–`9`, `f1`–`f12`, `space`, arrows). Empty = none. |
| `apps[].bundleID` | yes | Find one with `osascript -e 'id of app "Notes"'`. |
| `apps[].layout` | yes | `leftHalf`, `rightHalf`, `fullScreen`, `leftThird`, `middleThird`, `rightThird`, `leftTwoThirds`, `rightTwoThirds`. |
| `apps[].fallbackBundleIDs` | no | Tried in order if `bundleID` isn't installed. |
| `focusMode` | no | Runs the Shortcut `Focus <focusMode>`. Empty = leave Focus alone. |
| `id` | no | Generated if missing. Keeps the hotkey tied to the preset. |

`fullScreen` fills the screen's visible area (below the menu bar, beside the Dock).
It does not use macOS native full screen, which would move the app to its own Space.

## Releasing

To publish a build for the landing page's **Download for Mac** button:

1. Product > Archive, then **Distribute App > Developer ID** (needs a paid Apple
   Developer account to notarize) or **Copy App** for an unsigned build.
2. Zip the `.app` and attach it to a new release at
   <https://github.com/vishnu-vikas-5/workspace-presets/releases/new>.
