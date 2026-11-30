// Draws the installer window background (640×400 pt) at 1x and 2x.
// Usage: swift Scripts/make-dmg-background.swift <output-dir>
// Icon centres used by make-dmg.sh: app (170, 185), Applications (470, 185), top-left coordinates.
import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let W: CGFloat = 640, H: CGFloat = 400

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
func nscolor(_ hex: UInt32) -> NSColor { NSColor(cgColor: color(hex))! }

/// Draws centred, wrapped text inside `rect` given in top-left coordinates.
func paragraph(_ ctx: CGContext, _ s: NSAttributedString, in rect: CGRect) {
    let fs = CTFramesetterCreateWithAttributedString(s)
    let cgRect = CGRect(x: rect.minX, y: H - rect.maxY, width: rect.width, height: rect.height)
    let frame = CTFramesetterCreateFrame(fs, CFRange(location: 0, length: 0), CGPath(rect: cgRect, transform: nil), nil)
    CTFrameDraw(frame, ctx)
}

func attr(_ s: String, size: CGFloat, weight: NSFont.Weight = .regular, color c: UInt32) -> NSMutableAttributedString {
    let p = NSMutableParagraphStyle()
    p.alignment = .center
    p.lineSpacing = 2
    return NSMutableAttributedString(string: s, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: nscolor(c), .paragraphStyle: p,
    ])
}

func draw(scale: CGFloat) -> CGImage {
    let ctx = CGContext(data: nil, width: Int(W * scale), height: Int(H * scale), bitsPerComponent: 8,
                        bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: scale, y: scale)
    ctx.interpolationQuality = .high

    // Background.
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                       colors: [color(0xFBFAFF), color(0xEDE9FE)] as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])

    // Heading.
    paragraph(ctx, attr("Install Logologo", size: 22, weight: .bold, color: 0x1E1B4B),
              in: CGRect(x: 0, y: 26, width: W, height: 32))
    paragraph(ctx, attr("Drag the app onto your Applications folder", size: 13, color: 0x6B7280),
              in: CGRect(x: 0, y: 60, width: W, height: 20))

    // Arrow from the app to Applications.
    let y = H - 185
    ctx.setStrokeColor(color(0x7C3AED, 0.85))
    ctx.setLineWidth(6)
    ctx.setLineCap(.round)
    ctx.setLineDash(phase: 0, lengths: [0.1, 14])
    ctx.move(to: CGPoint(x: 252, y: y)); ctx.addLine(to: CGPoint(x: 372, y: y)); ctx.strokePath()
    ctx.setLineDash(phase: 0, lengths: [])
    ctx.setFillColor(color(0x7C3AED, 0.9))
    ctx.move(to: CGPoint(x: 392, y: y))
    ctx.addLine(to: CGPoint(x: 372, y: y + 13))
    ctx.addLine(to: CGPoint(x: 372, y: y - 13))
    ctx.closePath(); ctx.fillPath()

    // First-launch help card.
    let card = CGRect(x: 48, y: H - 384, width: W - 96, height: 82)
    ctx.addPath(CGPath(roundedRect: card, cornerWidth: 14, cornerHeight: 14, transform: nil))
    ctx.setFillColor(color(0xFFFFFF, 0.75)); ctx.fillPath()
    ctx.addPath(CGPath(roundedRect: card.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 14, cornerHeight: 14, transform: nil))
    ctx.setStrokeColor(color(0xDDD6FE)); ctx.setLineWidth(1); ctx.strokePath()

    let help = attr("First launch blocked by macOS?\n", size: 12.5, weight: .semibold, color: 0x1F2937)
    help.append(attr("Logologo is free and not notarized by Apple. Open System Settings → Privacy & Security,\n"
                     + "scroll down and click “Open Anyway”. You only need to do this once.",
                     size: 11.5, color: 0x4B5563))
    paragraph(ctx, help, in: CGRect(x: 60, y: 316, width: W - 120, height: 64))

    return ctx.makeImage()!
}

func writePNG(_ img: CGImage, _ url: URL, dpi: CGFloat) {
    let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, img, [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi] as CFDictionary)
    precondition(CGImageDestinationFinalize(d))
}

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
writePNG(draw(scale: 1), out.appendingPathComponent("background.png"), dpi: 72)
writePNG(draw(scale: 2), out.appendingPathComponent("background@2x.png"), dpi: 144)
print("Wrote background.png and background@2x.png to \(out.path)")
