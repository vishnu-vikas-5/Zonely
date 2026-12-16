import CoreGraphics

/// Where a window goes on its screen. Stored in presets.json by its raw value.
enum WindowLayout: String, Codable, CaseIterable, Identifiable {
    case leftHalf
    case rightHalf
    case fullScreen
    case leftThird
    case middleThird
    case rightThird
    case leftTwoThirds
    case rightTwoThirds

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leftHalf: return "Left half"
        case .rightHalf: return "Right half"
        case .fullScreen: return "Full screen"
        case .leftThird: return "Left third"
        case .middleThird: return "Middle third"
        case .rightThird: return "Right third"
        case .leftTwoThirds: return "Left two thirds"
        case .rightTwoThirds: return "Right two thirds"
        }
    }

    /// The target rectangle inside `area`. Works in any coordinate space whose
    /// x grows to the right; the y range is kept as the full height of `area`.
    func frame(in area: CGRect) -> CGRect {
        let w = area.width
        let third = (w / 3).rounded(.down)
        let half = (w / 2).rounded(.down)

        switch self {
        case .leftHalf:
            return CGRect(x: area.minX, y: area.minY, width: half, height: area.height)
        case .rightHalf:
            return CGRect(x: area.minX + half, y: area.minY, width: w - half, height: area.height)
        case .fullScreen:
            return area
        case .leftThird:
            return CGRect(x: area.minX, y: area.minY, width: third, height: area.height)
        case .middleThird:
            return CGRect(x: area.minX + third, y: area.minY, width: third, height: area.height)
        case .rightThird:
            return CGRect(x: area.minX + 2 * third, y: area.minY, width: w - 2 * third, height: area.height)
        case .leftTwoThirds:
            return CGRect(x: area.minX, y: area.minY, width: 2 * third, height: area.height)
        case .rightTwoThirds:
            return CGRect(x: area.minX + third, y: area.minY, width: w - third, height: area.height)
        }
    }
}
