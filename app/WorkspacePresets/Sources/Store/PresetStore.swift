import Foundation
import Combine

/// Loads and saves presets.json in
/// ~/Library/Application Support/WorkspacePresets/presets.json
@MainActor
final class PresetStore: ObservableObject {
    @Published private(set) var presets: [Preset] = []
    /// Set when presets.json exists but could not be read. The file is left
    /// untouched so the user can fix it by hand.
    @Published private(set) var loadError: String?

    let fileURL: URL

    init(fileURL: URL = PresetStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
    }

    nonisolated static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base
            .appendingPathComponent("WorkspacePresets", isDirectory: true)
            .appendingPathComponent("presets.json", isDirectory: false)
    }

    // MARK: - Loading and saving

    func load() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else {
            presets = DefaultPresets.all
            loadError = nil
            save()
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            presets = try JSONDecoder().decode([Preset].self, from: data)
            loadError = nil
        } catch {
            NSLog("WorkspacePresets: could not read \(fileURL.path): \(error)")
            loadError = "Could not read presets.json: \(error.localizedDescription)"
            presets = DefaultPresets.all
        }
    }

    func save() {
        // Never overwrite a file we failed to parse; the user may be editing it.
        guard loadError == nil else { return }
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(presets)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("WorkspacePresets: could not save presets: \(error)")
        }
    }

    // MARK: - Editing

    func add(_ preset: Preset) {
        presets.append(preset)
        save()
    }

    func update(_ preset: Preset) {
        guard let index = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        presets[index] = preset
        save()
    }

    func delete(id: Preset.ID) {
        presets.removeAll { $0.id == id }
        save()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        presets.move(fromOffsets: source, toOffset: destination)
        save()
    }

    /// Replaces the file with the default presets (used by "Reset to defaults").
    func resetToDefaults() {
        loadError = nil
        presets = DefaultPresets.all
        save()
    }
}
