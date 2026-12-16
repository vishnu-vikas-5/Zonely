import AppKit
import ApplicationServices

/// Moves and resizes other apps' windows with the Accessibility API.
///
/// Coordinate note: AppKit (NSScreen) puts the origin at the bottom-left of
/// the primary screen with y growing upwards. The Accessibility API puts the
/// origin at the top-left of the primary screen with y growing downwards.
/// `axRect(fromCocoa:)` converts between the two.
@MainActor
enum WindowManager {
    enum PlacementError: LocalizedError {
        case notTrusted
        case noWindow(String)
        case noScreen

        var errorDescription: String? {
            switch self {
            case .notTrusted:
                return "Workspace Presets needs Accessibility access to arrange windows."
            case .noWindow(let name):
                return "\(name) didn't open a window in time, so it wasn't arranged."
            case .noScreen:
                return "No screen found to arrange windows on."
            }
        }
    }

    /// Waits up to `timeout` seconds for the app's main window, then moves it
    /// into `layout` on the screen that currently holds the mouse pointer.
    static func place(_ app: NSRunningApplication, layout: WindowLayout, timeout: TimeInterval = 10) async throws {
        guard AXIsProcessTrusted() else { throw PlacementError.notTrusted }

        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        let deadline = Date().addingTimeInterval(timeout)
        var window = mainWindow(of: axApp)
        while window == nil, Date() < deadline {
            try? await Task.sleep(nanoseconds: 250_000_000)
            window = mainWindow(of: axApp)
        }
        guard let window else {
            throw PlacementError.noWindow(app.localizedName ?? app.bundleIdentifier ?? "The app")
        }

        guard let screen = targetScreen() else { throw PlacementError.noScreen }

        // Leave native full screen first; it lives in its own Space and
        // ignores position/size changes.
        if boolAttribute(window, "AXFullScreen") == true {
            AXUIElementSetAttributeValue(window, "AXFullScreen" as CFString, kCFBooleanFalse)
            try? await Task.sleep(nanoseconds: 900_000_000)
        }
        if boolAttribute(window, kAXMinimizedAttribute) == true {
            AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        }

        let target = layout.frame(in: axRect(fromCocoa: screen.visibleFrame))
        setFrame(of: window, in: axApp, to: target)
    }

    // MARK: - Helpers

    /// The screen under the mouse pointer, so presets follow the user.
    static func targetScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main ?? NSScreen.screens.first
    }

    /// Converts an AppKit screen rect to Accessibility (top-left origin) coordinates.
    static func axRect(fromCocoa rect: CGRect) -> CGRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? rect.maxY
        return CGRect(
            x: rect.minX,
            y: primaryHeight - rect.maxY,
            width: rect.width,
            height: rect.height
        )
    }

    private static func mainWindow(of axApp: AXUIElement) -> AXUIElement? {
        if let main = elementAttribute(axApp, kAXMainWindowAttribute), isStandardWindow(main) {
            return main
        }
        if let focused = elementAttribute(axApp, kAXFocusedWindowAttribute), isStandardWindow(focused) {
            return focused
        }
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &value) == .success,
              let windows = value as? [AXUIElement] else {
            return nil
        }
        return windows.first(where: isStandardWindow)
    }

    private static func isStandardWindow(_ window: AXUIElement) -> Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXSubroleAttribute as CFString, &value) == .success,
              let subrole = value as? String else {
            // Some apps don't report a subrole; accept the window.
            return true
        }
        return subrole == (kAXStandardWindowSubrole as String)
    }

    private static func elementAttribute(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let value,
              CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }
        return (value as! AXUIElement)
    }

    private static func boolAttribute(_ element: AXUIElement, _ attribute: String) -> Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
            return nil
        }
        return (value as? NSNumber)?.boolValue
    }

    private static func setFrame(of window: AXUIElement, in axApp: AXUIElement, to frame: CGRect) {
        // Apps with "enhanced user interface" on (often turned on by screen
        // readers or other window managers) animate every change and may
        // ignore the second one. Turn it off while we move the window.
        let enhancedKey = "AXEnhancedUserInterface" as CFString
        let hadEnhancedUI = boolAttribute(axApp, enhancedKey as String) == true
        if hadEnhancedUI {
            AXUIElementSetAttributeValue(axApp, enhancedKey, kCFBooleanFalse)
        }

        var size = frame.size
        var origin = frame.origin
        // Size, then position, then size again: shrinking first lets the
        // window move onto a smaller screen, and the second resize corrects
        // apps that clamp their size to the screen they were on.
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }
        if let positionValue = AXValueCreate(.cgPoint, &origin) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        }
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }

        AXUIElementPerformAction(window, kAXRaiseAction as CFString)

        if hadEnhancedUI {
            AXUIElementSetAttributeValue(axApp, enhancedKey, kCFBooleanTrue)
        }
    }
}
