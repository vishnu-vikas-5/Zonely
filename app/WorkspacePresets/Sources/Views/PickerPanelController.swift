import AppKit
import SwiftUI

/// A borderless-looking panel that can take keyboard focus.
private final class PickerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Shows and hides the preset picker near the centre of the active screen.
@MainActor
final class PickerPanelController: NSObject, NSWindowDelegate {
    private var panel: NSPanel?

    var isVisible: Bool { panel?.isVisible ?? false }

    func toggle(presets: [Preset], onChoose: @escaping (Preset) -> Void) {
        if isVisible {
            close(restoreFocus: true)
        } else {
            show(presets: presets, onChoose: onChoose)
        }
    }

    func show(presets: [Preset], onChoose: @escaping (Preset) -> Void) {
        close(restoreFocus: false)

        let view = PresetPickerView(
            presets: presets,
            onChoose: { [weak self] preset in
                self?.close(restoreFocus: false)
                onChoose(preset)
            },
            onCancel: { [weak self] in
                self?.close(restoreFocus: true)
            }
        )
        let hosting = NSHostingView(rootView: view)
        hosting.frame.size = hosting.fittingSize

        let panel = PickerPanel(
            contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
            styleMask: [.titled, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.delegate = self

        // Frosted background that follows light and dark mode.
        let effect = NSVisualEffectView()
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.addSubview(hosting)
        hosting.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: effect.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
        ])
        panel.contentView = effect

        if let screen = WindowManager.targetScreen() {
            let visible = screen.visibleFrame
            let size = panel.frame.size
            panel.setFrameOrigin(NSPoint(
                x: visible.midX - size.width / 2,
                y: visible.midY - size.height / 2 + visible.height * 0.12
            ))
        } else {
            panel.center()
        }

        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func close(restoreFocus: Bool) {
        guard let panel else { return }
        panel.delegate = nil
        panel.orderOut(nil)
        self.panel = nil
        if restoreFocus {
            // Hand focus back to the app the user was in.
            NSApp.hide(nil)
        }
    }

    // Clicking anywhere else dismisses the picker.
    func windowDidResignKey(_ notification: Notification) {
        close(restoreFocus: false)
    }
}
