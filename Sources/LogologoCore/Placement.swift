import CoreGraphics
import Foundation

public enum Preset: String, CaseIterable, Identifiable, Sendable {
    case diagonal, center, topLeft, topRight, bottomLeft, bottomRight

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .diagonal: "Diagonal"
        case .center: "Center"
        case .topLeft: "Top Left"
        case .topRight: "Top Right"
        case .bottomLeft: "Bottom Left"
        case .bottomRight: "Bottom Right"
        }
    }

    public var defaultScale: CGFloat {
        switch self {
        case .diagonal: 0.7
        case .center: 0.4
        default: 0.2
        }
    }
}

/// Where the logo goes. All values are relative to the target image so one
/// placement looks the same on images of any size or orientation.
public struct Placement: Equatable, Sendable {
    public var preset: Preset
    /// Logo width as a fraction of image width (diagonal: fraction of the diagonal length).
    public var scale: CGFloat
    /// Nudge as a fraction of image width / height, in top-left coordinates (+y is down).
    public var offset: CGPoint
    /// Logo opacity, 0 (invisible) to 1 (fully opaque).
    public var opacity: CGFloat

    public init(preset: Preset, scale: CGFloat? = nil, offset: CGPoint = .zero, opacity: CGFloat = 1) {
        self.preset = preset
        self.scale = scale ?? preset.defaultScale
        self.offset = offset
        self.opacity = min(max(opacity, 0), 1)
    }

    public static let marginFraction: CGFloat = 0.03

    public struct Frame: Equatable, Sendable {
        /// Center of the logo in top-left pixel coordinates.
        public var center: CGPoint
        /// Unrotated logo size in pixels.
        public var size: CGSize
        /// Rotation in radians; negative = counter-clockwise on screen.
        public var angle: CGFloat
    }

    public func frame(imageSize: CGSize, logoSize: CGSize) -> Frame {
        let w = imageSize.width, h = imageSize.height
        guard w > 0, h > 0, logoSize.width > 0, logoSize.height > 0 else {
            return Frame(center: .zero, size: .zero, angle: 0)
        }
        let aspect = logoSize.height / logoSize.width
        let margin = min(w, h) * Self.marginFraction

        let logoW: CGFloat
        var angle: CGFloat = 0
        if preset == .diagonal {
            logoW = (w * w + h * h).squareRoot() * scale
            angle = -atan2(h, w)
        } else {
            logoW = w * scale
        }
        let size = CGSize(width: logoW, height: logoW * aspect)

        var c: CGPoint
        switch preset {
        case .diagonal, .center: c = CGPoint(x: w / 2, y: h / 2)
        case .topLeft: c = CGPoint(x: margin + size.width / 2, y: margin + size.height / 2)
        case .topRight: c = CGPoint(x: w - margin - size.width / 2, y: margin + size.height / 2)
        case .bottomLeft: c = CGPoint(x: margin + size.width / 2, y: h - margin - size.height / 2)
        case .bottomRight: c = CGPoint(x: w - margin - size.width / 2, y: h - margin - size.height / 2)
        }
        c.x += offset.x * w
        c.y += offset.y * h
        return Frame(center: c, size: size, angle: angle)
    }
}
