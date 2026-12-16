import Foundation

/// One app inside a preset and where its window goes.
struct PresetApp: Codable, Identifiable, Hashable {
    var id: UUID
    /// Bundle identifier, e.g. "com.apple.Terminal".
    var bundleID: String
    var layout: WindowLayout
    /// Optional: tried in order when `bundleID` is not installed
    /// (e.g. VS Code first, Xcode as the fallback).
    var fallbackBundleIDs: [String]

    init(id: UUID = UUID(), bundleID: String, layout: WindowLayout, fallbackBundleIDs: [String] = []) {
        self.id = id
        self.bundleID = bundleID
        self.layout = layout
        self.fallbackBundleIDs = fallbackBundleIDs
    }

    enum CodingKeys: String, CodingKey {
        case id, bundleID, layout, fallbackBundleIDs
    }

    // Hand-written so that `id` and `fallbackBundleIDs` are optional in the
    // JSON: a user can write just { "bundleID": ..., "layout": ... }.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        bundleID = try c.decode(String.self, forKey: .bundleID)
        layout = try c.decode(WindowLayout.self, forKey: .layout)
        fallbackBundleIDs = try c.decodeIfPresent([String].self, forKey: .fallbackBundleIDs) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(bundleID, forKey: .bundleID)
        try c.encode(layout, forKey: .layout)
        if !fallbackBundleIDs.isEmpty {
            try c.encode(fallbackBundleIDs, forKey: .fallbackBundleIDs)
        }
    }

    /// The bundle IDs to try, in order.
    var candidateBundleIDs: [String] { [bundleID] + fallbackBundleIDs }
}

/// A named workspace: apps + layout + Focus mode + its own hotkey.
///
/// JSON schema (presets.json is an array of these):
/// {
///   "id": "UUID (optional, generated if missing)",
///   "name": "Coding",
///   "hotkey": "ctrl+opt+1",          // optional, "" or missing = none
///   "apps": [ { "bundleID": "com.apple.Terminal", "layout": "rightThird" } ],
///   "focusMode": "Work"               // optional, "" or missing = leave Focus alone
/// }
struct Preset: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var hotkey: String
    var apps: [PresetApp]
    var focusMode: String

    init(id: UUID = UUID(), name: String, hotkey: String = "", apps: [PresetApp] = [], focusMode: String = "") {
        self.id = id
        self.name = name
        self.hotkey = hotkey
        self.apps = apps
        self.focusMode = focusMode
    }

    enum CodingKeys: String, CodingKey {
        case id, name, hotkey, apps, focusMode
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        hotkey = try c.decodeIfPresent(String.self, forKey: .hotkey) ?? ""
        apps = try c.decodeIfPresent([PresetApp].self, forKey: .apps) ?? []
        focusMode = try c.decodeIfPresent(String.self, forKey: .focusMode) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(hotkey, forKey: .hotkey)
        try c.encode(apps, forKey: .apps)
        try c.encode(focusMode, forKey: .focusMode)
    }
}
