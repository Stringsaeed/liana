import CoreGraphics

public enum PickerPosition: String, Codable, CaseIterable, Sendable {
    case pointer
    case center
}

public enum PickerPlacement {
    private static let screenMargin: CGFloat = 8

    /// Returns a frame that is always fully inside `visibleFrame`, in AppKit coordinates.
    ///
    /// - Parameter anchor: The point inside the panel, measured from its top left, to put under the pointer.
    public static func frame(
        size: CGSize,
        position: PickerPosition,
        pointer: CGPoint,
        anchor: CGPoint,
        visibleFrame: CGRect
    ) -> CGRect {
        let bounds = visibleFrame.insetBy(dx: screenMargin, dy: screenMargin)
        let size = CGSize(width: min(size.width, bounds.width), height: min(size.height, bounds.height))

        let origin = switch position {
        case .pointer:
            CGPoint(x: pointer.x - anchor.x, y: pointer.y + anchor.y - size.height)
        case .center:
            CGPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2)
        }
        return CGRect(
            x: min(max(origin.x, bounds.minX), bounds.maxX - size.width).rounded(),
            y: min(max(origin.y, bounds.minY), bounds.maxY - size.height).rounded(),
            width: size.width,
            height: size.height
        )
    }
}
