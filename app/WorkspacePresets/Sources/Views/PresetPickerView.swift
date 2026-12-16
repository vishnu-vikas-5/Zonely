import SwiftUI

/// The list shown by the global hotkey. Press 1–9, click a row, or Esc.
struct PresetPickerView: View {
    let presets: [Preset]
    let onChoose: (Preset) -> Void
    let onCancel: () -> Void

    @State private var hovered: Preset.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Choose a workspace")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.bottom, 2)

            if presets.isEmpty {
                Text("No presets yet. Add one in Settings.")
                    .foregroundStyle(.secondary)
                    .padding(8)
            }

            ForEach(Array(presets.prefix(9).enumerated()), id: \.element.id) { index, preset in
                Button {
                    onChoose(preset)
                } label: {
                    row(index: index, preset: preset)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: [])
                .onHover { inside in hovered = inside ? preset.id : nil }
            }

            // Invisible button so Esc closes the picker.
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .frame(width: 0, height: 0)
        }
        .padding(12)
        .frame(width: 380)
    }

    private func row(index: Int, preset: Preset) -> some View {
        HStack(spacing: 12) {
            Text("\(index + 1)")
                .font(.system(.body, design: .rounded).weight(.semibold))
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor.opacity(0.18)))

            VStack(alignment: .leading, spacing: 2) {
                Text(preset.name).font(.title3.weight(.medium))
                Text(summary(of: preset))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            HStack(spacing: -6) {
                ForEach(preset.apps.prefix(4)) { app in
                    if let icon = AppLauncher.icon(for: app.bundleID) {
                        Image(nsImage: icon).resizable().frame(width: 22, height: 22)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(hovered == preset.id ? Color.accentColor.opacity(0.12) : Color.clear)
        )
    }

    private func summary(of preset: Preset) -> String {
        let apps = preset.apps.map { AppLauncher.displayName(for: $0.bundleID) }.joined(separator: ", ")
        let focus = preset.focusMode.isEmpty ? "" : " · Focus: \(preset.focusMode)"
        return (apps.isEmpty ? "No apps" : apps) + focus
    }
}
