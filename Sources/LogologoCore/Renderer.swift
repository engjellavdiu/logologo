import CoreGraphics
import Foundation

public enum RendererError: LocalizedError {
    case contextFailed

    public var errorDescription: String? { "Could not create a drawing context for the image." }
}

public enum Renderer {
    /// Draws `logo` on top of `image` according to `placement`. Returns a new image.
    public static func render(image: CGImage, logo: CGImage, placement: Placement) throws -> CGImage {
        let w = image.width, h = image.height
        let space: CGColorSpace = {
            if let cs = image.colorSpace, cs.model == .rgb { return cs }
            return CGColorSpace(name: CGColorSpace.sRGB)!
        }()
        guard let ctx = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw RendererError.contextFailed }

        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

        let f = placement.frame(
            imageSize: CGSize(width: w, height: h),
            logoSize: CGSize(width: logo.width, height: logo.height))
        // Frame is in top-left coordinates with clockwise-positive angles; CG is bottom-left, y-up.
        ctx.translateBy(x: f.center.x, y: CGFloat(h) - f.center.y)
        ctx.rotate(by: -f.angle)
        ctx.setAlpha(min(max(placement.opacity, 0), 1))
        ctx.draw(logo, in: CGRect(x: -f.size.width / 2, y: -f.size.height / 2,
                                  width: f.size.width, height: f.size.height))

        guard let out = ctx.makeImage() else { throw RendererError.contextFailed }
        return out
    }
}
