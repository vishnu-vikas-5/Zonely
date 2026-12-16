import SwiftUI
import UniformTypeIdentifiers

/// Edits one preset. Every change is saved to presets.json straight away.
struct PresetEditorView: View {
    @EnvironmentObject private var store: PresetStore
    @EnvironmentObject private var state: AppState
    @State private var draft: Preset

    init(preset: Preset) {
        _draft = State(initialValue: preset)
    }

    var body: some View {
        Form {
            Section("Preset") {
                TextField("Name", text: $draft.name)

                VStack(alignment: .leading, spacing: 4) {
                    TextField("Hotkey", text: $draft.hotkey, prompt: Text("ctrl+opt+1"))
                    if HotkeyParser.isValid(draft.hotkey) {
                        Text(draft.hotkey.isEmpty
                             ? "No hotkey. Use the picker to run this preset."
                             : "Runs from anywhere with \(HotkeyParser.symbols(for: draft.hotkey)).")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Use modifiers plus a key, like ctrl+opt+1 or cmd+shift+k.")
                            .font(.caption).foregroundStyle(.red)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        TextField("Focus mode", text: $draft.focusMode, prompt: Text("Work"))
                        Button("Test") {
                            Task { await state.testFocus(draft.focusMode) }
                        }
                        .disabled(draft.focusMode.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    Text(draft.focusMode.isEmpty
                         ? "Leave empty to keep the current Focus."
                         : "Runs the Shortcut named “\(FocusModeController.shortcutName(for: draft.focusMode))”.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Section("Apps and layout") {
                if draft.apps.isEmpty {
                    Text("No apps yet.").foregroundStyle(.secondary)
                }
                ForEach($draft.apps) { $app in
                    AppRow(app: $app) {
                        draft.apps.removeAll { $0.id == app.id }
                    }
                }
                .onMove { draft.apps.move(fromOffsets: $0, toOffset: $1) }

                HStack {
                    Button {
                        chooseApp()
                    } label: {
                        Label("Add App…", systemImage: "plus")
                    }
                    Spacer()
                    Text("Windows are arranged in this order, so the last app ends up on top.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Section {
                HStack {
                    Button("Run Now") {
                        state.run(draft)
                    }
                    Spacer()
                    Button("Delete Preset", role: .destructive) {
                        store.delete(id: draft.id)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: draft) { newValue in
            store.update(newValue)
        }
    }

    /// Lets the user pick an .app in /Applications and adds its bundle ID.
    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.title = "Choose an app"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            guard let bundleID = Bundle(url: url)?.bundleIdentifier else { continue }
            draft.apps.append(PresetApp(bundleID: bundleID, layout: .fullScreen))
        }
    }
}

/// One app inside the editor: icon, name, bundle ID, layout and fallbacks.
private struct AppRow: View {
    @Binding var app: PresetApp
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                if let icon = AppLauncher.icon(for: app.bundleID) {
                    Image(nsImage: icon).resizable().frame(width: 24, height: 24)
                } else {
                    Image(systemName: "questionmark.app.dashed")
                        .frame(width: 24, height: 24)
                        .foregroundStyle(.secondary)
                }
                TextField("Bundle ID", text: $app.bundleID, prompt: Text("com.apple.Terminal"))
                    .textFieldStyle(.roundedBorder)
                Picker("Layout", selection: $app.layout) {
                    ForEach(WindowLayout.allCases) { layout in
                        Text(layout.displayName).tag(layout)
                    }
                }
                .labelsHidden()
                .frame(width: 150)
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.borderless)
                .help("Remove this app")
            }
            HStack {
                Text(AppLauncher.isInstalled(app.bundleID)
                     ? AppLauncher.displayName(for: app.bundleID)
                     : "Not installed")
                    .font(.caption)
                    .foregroundStyle(AppLauncher.isInstalled(app.bundleID) ? Color.secondary : Color.orange)
                    .frame(width: 110, alignment: .leading)
                TextField("Fallbacks", text: fallbacks, prompt: Text("Fallback bundle IDs, comma separated"))
                    .textFieldStyle(.roundedBorder)
                    .font(.caption)
            }
            .padding(.leading, 34)
        }
        .padding(.vertical, 2)
    }

    private var fallbacks: Binding<String> {
        Binding(
            get: { app.fallbackBundleIDs.joined(separator: ", ") },
            set: { text in
                app.fallbackBundleIDs = text
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            }
        )
    }
}
