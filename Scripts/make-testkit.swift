// Generates TestKit/: sample photos (mixed formats, sizes, an EXIF-rotated JPEG,
// a subfolder and a non-image that must be ignored) plus a transparent logo PNG.
// Usage: swift Scripts/make-testkit.swift   (run from the project root)
import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func makeContext(_ w: Int, _ h: Int) -> CGContext {
    CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpace(name: CGColorSpace.sRGB)!,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

func text(_ ctx: CGContext, _ s: String, size: CGFloat, at p: CGPoint, color c: NSColor = .white) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: .heavy), .foregroundColor: c,
    ]))
    let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: p.x - b.midX, y: p.y - b.midY)
    CTLineDraw(line, ctx)
}

/// A labelled test photo: gradient, grid, and coloured corner markers
/// (TL red, TR green, BL blue, BR yellow) so orientation mistakes are obvious.
func photo(_ w: Int, _ h: Int, label: String, colors: (UInt32, UInt32)) -> CGImage {
    let ctx = makeContext(w, h)
    let W = CGFloat(w), H = CGFloat(h)
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                       colors: [color(colors.0), color(colors.1)] as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])

    ctx.setStrokeColor(color(0xFFFFFF, 0.18)); ctx.setLineWidth(max(W, H) / 800)
    let step = min(W, H) / 8
    var x: CGFloat = 0; while x <= W { ctx.move(to: CGPoint(x: x, y: 0)); ctx.addLine(to: CGPoint(x: x, y: H)); x += step }
    var y: CGFloat = 0; while y <= H { ctx.move(to: CGPoint(x: 0, y: y)); ctx.addLine(to: CGPoint(x: W, y: y)); y += step }
    ctx.strokePath()

    let m = min(W, H) * 0.16
    let markers: [(String, UInt32, CGPoint)] = [
        ("TL", 0xEF4444, CGPoint(x: m / 2, y: H - m / 2)), ("TR", 0x22C55E, CGPoint(x: W - m / 2, y: H - m / 2)),
        ("BL", 0x3B82F6, CGPoint(x: m / 2, y: m / 2)), ("BR", 0xEAB308, CGPoint(x: W - m / 2, y: m / 2)),
    ]
    for (name, c, p) in markers {
        ctx.setFillColor(color(c)); ctx.fill(CGRect(x: p.x - m / 2, y: p.y - m / 2, width: m, height: m))
        text(ctx, name, size: m * 0.4, at: p)
    }
    text(ctx, "▲ TOP", size: min(W, H) * 0.07, at: CGPoint(x: W / 2, y: H - m / 2))
    text(ctx, label, size: min(W, H) * 0.08, at: CGPoint(x: W / 2, y: H / 2 + min(W, H) * 0.05))
    text(ctx, "\(w) × \(h)", size: min(W, H) * 0.05, at: CGPoint(x: W / 2, y: H / 2 - min(W, H) * 0.06),
         color: NSColor.white.withAlphaComponent(0.8))
    return ctx.makeImage()!
}

/// Returns pixels rotated 90° counter-clockwise; with EXIF orientation 6 viewers show it upright.
func storedForOrientation6(_ upright: CGImage) -> CGImage {
    let ctx = makeContext(upright.height, upright.width)
    ctx.translateBy(x: CGFloat(upright.height), y: 0)
    ctx.rotate(by: .pi / 2)
    ctx.draw(upright, in: CGRect(x: 0, y: 0, width: upright.width, height: upright.height))
    return ctx.makeImage()!
}

func write(_ img: CGImage, _ url: URL, _ type: UTType, props: [CFString: Any] = [:]) {
    let d = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil)!
    var p = props
    p[kCGImageDestinationLossyCompressionQuality] = 0.9
    CGImageDestinationAddImage(d, img, p as CFDictionary)
    precondition(CGImageDestinationFinalize(d), "write failed: \(url.lastPathComponent)")
}

func logo() -> CGImage {
    let w = 900, h = 300
    let ctx = makeContext(w, h)
    let r = CGRect(x: 20, y: 20, width: w - 40, height: h - 40)
    ctx.addPath(CGPath(roundedRect: r, cornerWidth: 60, cornerHeight: 60, transform: nil))
    ctx.setFillColor(color(0x111827, 0.55)); ctx.fillPath()
    ctx.addPath(CGPath(roundedRect: r.insetBy(dx: 8, dy: 8), cornerWidth: 52, cornerHeight: 52, transform: nil))
    ctx.setStrokeColor(color(0xFFFFFF, 0.9)); ctx.setLineWidth(10); ctx.strokePath()
    ctx.setFillColor(color(0xF43F5E)); ctx.fillEllipse(in: CGRect(x: 70, y: 80, width: 140, height: 140))
    text(ctx, "L", size: 100, at: CGPoint(x: 140, y: 150))
    text(ctx, "LOGOLOGO", size: 110, at: CGPoint(x: 545, y: 150))
    return ctx.makeImage()!
}

let fm = FileManager.default
let kit = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("TestKit")
if fm.fileExists(atPath: kit.path) { try fm.removeItem(at: kit) }
let photos = kit.appendingPathComponent("Photos")
let nested = photos.appendingPathComponent("Nested (should be ignored)")
try fm.createDirectory(at: nested, withIntermediateDirectories: true)

write(photo(4000, 3000, label: "Landscape JPEG", colors: (0x0EA5E9, 0x6366F1)),
      photos.appendingPathComponent("01 landscape.jpg"), .jpeg)
write(photo(2000, 3000, label: "Portrait JPEG", colors: (0xF97316, 0xDB2777)),
      photos.appendingPathComponent("02 portrait.jpg"), .jpeg)
write(storedForOrientation6(photo(3024, 2268, label: "Rotated (EXIF 6)", colors: (0x10B981, 0x0F766E))),
      photos.appendingPathComponent("03 rotated-iphone.jpg"), .jpeg,
      props: [kCGImagePropertyOrientation: 6])
write(photo(1600, 1600, label: "Square PNG", colors: (0x8B5CF6, 0x1E1B4B)),
      photos.appendingPathComponent("04 square.png"), .png)
write(photo(2400, 1600, label: "HEIC", colors: (0x64748B, 0x0F172A)),
      photos.appendingPathComponent("05 photo.heic"), .heic)
write(photo(300, 200, label: "Tiny", colors: (0xA3E635, 0x15803D)),
      photos.appendingPathComponent("06 tiny.jpg"), .jpeg)
write(photo(800, 600, label: "Nested", colors: (0x000000, 0x444444)),
      nested.appendingPathComponent("nested.jpg"), .jpeg)
try "Not an image — Logologo should skip this.".write(
    to: photos.appendingPathComponent("notes.txt"), atomically: true, encoding: .utf8)

write(logo(), kit.appendingPathComponent("logo.png"), .png)
print("Wrote \(kit.path)")
