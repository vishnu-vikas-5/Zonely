import SwiftUI
import KeyboardShortcuts

/// The settings window: a Presets tab to add, edit and delete presets, and a
/// General tab for the picker hotkey and permissions.
struct SettingsView: View {
    var body: some View {
        TabView {
            PresetsTab()
                .tabItem { Label("Presets", systemImage: "rectangle.3.group") }
            GeneralTab()
                .tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(minWidth: 760, minHeight: 520)
    }
}

private struct PresetsTab: View {
    @EnvironmentObject private var store: PresetStore
    @State private var selection: Preset.ID?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(store.presets) { preset in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(preset.name.isEmpty ? "Untitled" : preset.name)
                        if !preset.hotkey.isEmpty {
                            Text(HotkeyParser.symbols(for: preset.hotkey))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .tag(preset.id)
                }
                .onMove { store.move(fromOffsets: $0, toOffset: $1) }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 4) {
                    Button {
                        let preset = Preset(name: "New Preset")
                        store.add(preset)
                        selection = preset.id
                    } label: {
                        Image(systemName: "plus")
                    }
                    .help("Add a preset")
                    Button {
                        if let id = selection {
                            store.delete(id: id)
                            selection = store.presets.first?.id
                        }
                    } label: {
                        Image(systemName: "minus")
                    }
                    .disabled(selection == nil)
                    .help("Delete the selected preset")
                    Spacer()
                }
                .buttonStyle(.borderless)
                .padding(8)
            }
        } detail: {
            if let id = selection, let preset = store.presets.first(where: { $0.id == id }) {
                PresetEditorView(preset: preset)
                    .id(preset.id) // fresh editor state per preset
            } else {
                Text("Select a preset, or press + to add one.")
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            if selection == nil { selection = store.presets.first?.id }
        }
    }
}

private struct GeneralTab: View {
    @EnvironmentObject private var store: PresetStore
    @State private var trusted = AccessibilityPermission.isTrusted
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section("Hotkey") {
                KeyboardShortcuts.Recorder("Open the preset picker:", name: .openPicker)
                Text("Each preset can also have its own hotkey, set in the Presets tab.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Permissions") {
                HStack {
                    Image(systemName: trusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(trusted ? Color.green : Color.orange)
                    Text(trusted ? "Accessibility access is on." : "Accessibility access is needed to arrange windows.")
                    Spacer()
                    if !trusted {
                        Button("Grant Access…") {
                            AccessibilityPermission.requestIfNeeded()
                            AccessibilityPermission.openSystemSettings()
                        }
                    }
                }
            }

            Section("Presets file") {
                if let error = store.loadError {
                    Text(error).foregroundStyle(.red)
                }
                Text(store.fileURL.path)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                HStack {
                    Button("Show in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([store.fileURL])
                    }
                    Button("Reload") { store.load() }
                    Spacer()
                    Button("Reset to Defaults", role: .destructive) { store.resetToDefaults() }
                }
            }
        }
        .formStyle(.grouped)
        .onReceive(timer) { _ in trusted = AccessibilityPermission.isTrusted }
    }
}
