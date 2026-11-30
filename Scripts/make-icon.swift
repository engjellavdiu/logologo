// Draws the Logologo app icon and writes Resources/AppIcon.icns.
// Usage: swift Scripts/make-icon.swift   (run from the project root)
import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let S: CGFloat = 1024

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func linear(_ ctx: CGContext, _ colors: [CGColor], from: CGPoint, to: CGPoint) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func drawIcon() -> CGImage {
    let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high

    // App body: macOS-style rounded square with a soft drop shadow.
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let bodyPath = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.35))
    ctx.addPath(bodyPath); ctx.setFillColor(color(0x4B3FD6)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bodyPath); ctx.clip()
    linear(ctx, [color(0x6C7BFF), color(0x7A3FE0), color(0x5B21B6)],
           from: CGPoint(x: 200, y: 924), to: CGPoint(x: 824, y: 100))
    // Subtle top sheen.
    linear(ctx, [color(0xFFFFFF, 0.18), color(0xFFFFFF, 0)],
           from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 560))
    ctx.restoreGState()

    // Photo card, slightly tilted.
    let cardSize = CGSize(width: 560, height: 440)
    ctx.saveGState()
    ctx.translateBy(x: 492, y: 540)
    ctx.rotate(by: 6 * .pi / 180)
    let card = CGRect(x: -cardSize.width / 2, y: -cardSize.height / 2, width: cardSize.width, height: cardSize.height)
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: color(0x1E0B4D, 0.45))
    ctx.addPath(CGPath(roundedRect: card, cornerWidth: 34, cornerHeight: 34, transform: nil))
    ctx.setFillColor(color(0xFFFFFF)); ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)

    // Photo inside the card: sky, sun, mountains.
    let photo = card.insetBy(dx: 30, dy: 30)
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: photo, cornerWidth: 14, cornerHeight: 14, transform: nil)); ctx.clip()
    linear(ctx, [color(0x7DD3FC), color(0xE0F2FE)],
           from: CGPoint(x: 0, y: photo.maxY), to: CGPoint(x: 0, y: photo.minY))
    ctx.setFillColor(color(0xFBBF24))
    ctx.fillEllipse(in: CGRect(x: photo.minX + 70, y: photo.maxY - 150, width: 90, height: 90))

    let back = CGMutablePath()
    back.move(to: CGPoint(x: photo.minX - 10, y: photo.minY))
    back.addLine(to: CGPoint(x: photo.minX + 120, y: photo.minY + 170))
    back.addLine(to: CGPoint(x: photo.minX + 230, y: photo.minY + 90))
    back.addLine(to: CGPoint(x: photo.minX + 360, y: photo.minY + 250))
    back.addLine(to: CGPoint(x: photo.maxX + 10, y: photo.minY + 60))
    back.addLine(to: CGPoint(x: photo.maxX + 10, y: photo.minY))
    back.closeSubpath()
    ctx.addPath(back); ctx.setFillColor(color(0x34D399)); ctx.fillPath()

    let front = CGMutablePath()
    front.move(to: CGPoint(x: photo.minX - 10, y: photo.minY))
    front.addLine(to: CGPoint(x: photo.minX - 10, y: photo.minY + 60))
    front.addLine(to: CGPoint(x: photo.minX + 170, y: photo.minY + 130))
    front.addLine(to: CGPoint(x: photo.minX + 300, y: photo.minY + 40))
    front.addLine(to: CGPoint(x: photo.maxX + 10, y: photo.minY + 110))
    front.addLine(to: CGPoint(x: photo.maxX + 10, y: photo.minY))
    front.closeSubpath()
    ctx.addPath(front); ctx.setFillColor(color(0x059669)); ctx.fillPath()
    ctx.restoreGState()
    ctx.restoreGState()

    // Logo "stamp" overlapping the card's bottom-right corner.
    let c = CGPoint(x: 724, y: 300), r: CGFloat = 132
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x1E0B4D, 0.5))
    ctx.setFillColor(color(0xFFFFFF))
    ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
    ctx.restoreGState()

    ctx.saveGState()
    let inner = CGRect(x: c.x - r + 16, y: c.y - r + 16, width: 2 * (r - 16), height: 2 * (r - 16))
    ctx.addEllipse(in: inner); ctx.clip()
    linear(ctx, [color(0xFF8A4C), color(0xF43F5E)],
           from: CGPoint(x: inner.minX, y: inner.maxY), to: CGPoint(x: inner.maxX, y: inner.minY))
    ctx.restoreGState()

    // Bold "L" in the stamp.
    let font = CTFontCreateWithName("SF Pro Rounded Black" as CFString, 170, nil)
    let fallback = NSFont.systemFont(ofSize: 170, weight: .black)
    let useFont: CTFont = (CTFontCopyFullName(font) as String).contains("Rounded") ? font : fallback as CTFont
    let attr = NSAttributedString(string: "L", attributes: [
        .font: useFont, .foregroundColor: NSColor.white,
    ])
    let line = CTLineCreateWithAttributedString(attr)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: c.x - bounds.midX, y: c.y - bounds.midY)
    CTLineDraw(line, ctx)

    return ctx.makeImage()!
}

func writePNG(_ img: CGImage, to url: URL) {
    let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, img, nil)
    precondition(CGImageDestinationFinalize(d), "PNG write failed: \(url.path)")
}

func resized(_ img: CGImage, _ px: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: px, height: px))
    return ctx.makeImage()!
}

let fm = FileManager.default
let root = URL(fileURLWithPath: fm.currentDirectoryPath)
let resources = root.appendingPathComponent("Resources")
let iconset = fm.temporaryDirectory.appendingPathComponent("AppIcon-\(UUID().uuidString).iconset")
try fm.createDirectory(at: resources, withIntermediateDirectories: true)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

let master = drawIcon()
writePNG(master, to: resources.appendingPathComponent("AppIcon-1024.png"))
for base in [16, 32, 128, 256, 512] {
    writePNG(resized(master, base), to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    writePNG(resized(master, base * 2), to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}

let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", resources.appendingPathComponent("AppIcon.icns").path]
try p.run(); p.waitUntilExit()
try? fm.removeItem(at: iconset)
guard p.terminationStatus == 0 else { fatalError("iconutil failed") }
print("Wrote Resources/AppIcon.icns and Resources/AppIcon-1024.png")
