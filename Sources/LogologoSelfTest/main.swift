import CoreGraphics
import Foundation
import ImageIO
import LogologoCore
import UniformTypeIdentifiers

// Minimal test harness: `swift run LogologoSelfTest`. Exits non-zero on any failure.

var failures = 0
var checks = 0

func expect(_ cond: @autoclosure () -> Bool, _ msg: String, line: Int = #line) {
    checks += 1
    if !cond() {
        failures += 1
        print("  ✗ line \(line): \(msg)")
    }
}

func test(_ name: String, _ body: () throws -> Void) {
    print("• \(name)")
    do { try body() } catch {
        failures += 1
        print("  ✗ threw: \(error)")
    }
}

func close(_ a: CGFloat, _ b: CGFloat, _ eps: CGFloat = 0.001) -> Bool { abs(a - b) < eps }

func tempDir() throws -> URL {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("logologo-tests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
}

func writeImage(_ url: URL, type: UTType, w: Int, h: Int, rgba: (CGFloat, CGFloat, CGFloat, CGFloat),
                orientation: Int? = nil) throws {
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(red: rgba.0, green: rgba.1, blue: rgba.2, alpha: rgba.3)
    ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
    let d = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil)!
    var props: [CFString: Any] = [:]
    if let orientation { props[kCGImagePropertyOrientation] = orientation }
    CGImageDestinationAddImage(d, ctx.makeImage()!, props as CFDictionary)
    guard CGImageDestinationFinalize(d) else { throw CocoaError(.fileWriteUnknown) }
}

/// RGB of the pixel at top-left coordinates (x, y).
func pixel(_ img: CGImage, x: Int, y: Int) -> (r: UInt8, g: UInt8, b: UInt8) {
    var buf = [UInt8](repeating: 0, count: 4)
    let ctx = CGContext(data: &buf, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(img, in: CGRect(x: -x, y: -(img.height - 1 - y), width: img.width, height: img.height))
    return (buf[0], buf[1], buf[2])
}

let landscape = CGSize(width: 4000, height: 3000)
let portrait = CGSize(width: 3000, height: 4000)
let logoSize = CGSize(width: 200, height: 100)

// MARK: Placement

test("corner presets sit inside the margin (landscape + portrait)") {
    for image in [landscape, portrait] {
        let m = min(image.width, image.height) * Placement.marginFraction
        for preset in [Preset.topLeft, .topRight, .bottomLeft, .bottomRight] {
            let f = Placement(preset: preset).frame(imageSize: image, logoSize: logoSize)
            let minX = f.center.x - f.size.width / 2, maxX = f.center.x + f.size.width / 2
            let minY = f.center.y - f.size.height / 2, maxY = f.center.y + f.size.height / 2
            expect(f.angle == 0, "\(preset) angle")
            expect(close(f.size.width, image.width * preset.defaultScale), "\(preset) width")
            expect(close(f.size.height, f.size.width / 2), "\(preset) aspect")
            switch preset {
            case .topLeft: expect(close(minX, m) && close(minY, m), "topLeft edges")
            case .topRight: expect(close(maxX, image.width - m) && close(minY, m), "topRight edges")
            case .bottomLeft: expect(close(minX, m) && close(maxY, image.height - m), "bottomLeft edges")
            case .bottomRight: expect(close(maxX, image.width - m) && close(maxY, image.height - m), "bottomRight edges")
            default: break
            }
        }
    }
}

test("center preset is centered") {
    let f = Placement(preset: .center).frame(imageSize: landscape, logoSize: logoSize)
    expect(f.center == CGPoint(x: 2000, y: 1500), "center")
    expect(f.angle == 0, "angle")
}

test("diagonal runs bottom-left to top-right across the center") {
    let f = Placement(preset: .diagonal).frame(imageSize: landscape, logoSize: logoSize)
    expect(f.center == CGPoint(x: 2000, y: 1500), "center")
    expect(close(f.angle, -atan2(3000, 4000)), "angle")
    expect(close(f.size.width, 5000 * 0.7), "width is 70% of diagonal")
}

test("offset is a fraction of image size") {
    let p = Placement(preset: .center, offset: CGPoint(x: 0.1, y: -0.2))
    let f = p.frame(imageSize: landscape, logoSize: logoSize)
    expect(f.center == CGPoint(x: 2400, y: 900), "moved center \(f.center)")
}

// MARK: Export

test("unique names never collide") {
    let dir = try tempDir()
    let a = Exporter.uniqueURL(in: dir, base: "photo", ext: "jpg")
    expect(a.lastPathComponent == "photo.jpg", "first name")
    FileManager.default.createFile(atPath: a.path, contents: Data())
    let b = Exporter.uniqueURL(in: dir, base: "photo", ext: "jpg")
    expect(b.lastPathComponent == "photo (2).jpg", "second name \(b.lastPathComponent)")
}

test("default output folder is a sibling and increments") {
    let dir = try tempDir()
    let src = dir.appendingPathComponent("a.png")
    expect(Exporter.defaultOutputFolder(for: [src])?.lastPathComponent == "logologo", "first folder")
    try FileManager.default.createDirectory(at: dir.appendingPathComponent("logologo"), withIntermediateDirectories: true)
    expect(Exporter.defaultOutputFolder(for: [src])?.lastPathComponent == "logologo 2", "second folder")
}

test("export writes a copy and leaves the original byte-identical") {
    let dir = try tempDir()
    let src = dir.appendingPathComponent("photo.jpg")
    try writeImage(src, type: .jpeg, w: 400, h: 300, rgba: (0, 0, 1, 1))
    let logoURL = dir.appendingPathComponent("logo.png")
    try writeImage(logoURL, type: .png, w: 100, h: 50, rgba: (1, 0, 0, 1))
    let before = try Data(contentsOf: src)

    let logo = try ImageLoader.load(logoURL).image
    let out = dir.appendingPathComponent("logologo")
    let placement = Placement(preset: .center, scale: 0.5)
    let r1 = try Exporter.exportOne(source: src, logo: logo, placement: placement, outputDir: out)
    let r2 = try Exporter.exportOne(source: src, logo: logo, placement: placement, outputDir: out)

    let after = try Data(contentsOf: src)
    expect(after == before, "original unchanged")
    expect(r1.lastPathComponent == "photo.jpg", "first copy name")
    expect(r2.lastPathComponent == "photo (2).jpg", "second copy name")
    expect(r1.deletingLastPathComponent().lastPathComponent == "logologo", "copy in logologo/")

    let img = try ImageLoader.load(r1).image
    expect(img.width == 400 && img.height == 300, "size kept")
    let c = pixel(img, x: 200, y: 150), corner = pixel(img, x: 5, y: 5)
    expect(c.r > 200 && c.b < 60, "logo drawn at center \(c)")
    expect(corner.b > 200 && corner.r < 60, "corner untouched \(corner)")

    let leftovers = try FileManager.default.contentsOfDirectory(atPath: out.path).filter { $0.hasPrefix(".") }
    expect(leftovers.isEmpty, "no temp files left")
}

test("top-left logo lands at the top-left of the output (orientation-correct)") {
    let dir = try tempDir()
    // Stored 300×400 with EXIF orientation 6 (rotate 90° CW) → displays as 400×300.
    let src = dir.appendingPathComponent("rot.jpg")
    try writeImage(src, type: .jpeg, w: 300, h: 400, rgba: (0, 0, 1, 1), orientation: 6)
    let logoURL = dir.appendingPathComponent("logo.png")
    try writeImage(logoURL, type: .png, w: 100, h: 100, rgba: (1, 0, 0, 1))
    let logo = try ImageLoader.load(logoURL).image
    let r = try Exporter.exportOne(source: src, logo: logo, placement: Placement(preset: .topLeft, scale: 0.25),
                                   outputDir: dir.appendingPathComponent("out"))
    let img = try ImageLoader.load(r).image
    expect(img.width == 400 && img.height == 300, "oriented size \(img.width)×\(img.height)")
    let tl = pixel(img, x: 40, y: 40), br = pixel(img, x: 360, y: 260)
    expect(tl.r > 200 && tl.b < 60, "logo at top-left \(tl)")
    expect(br.b > 200 && br.r < 60, "bottom-right untouched \(br)")
}

test("transparent logo areas let the photo show through") {
    let dir = try tempDir()
    let src = dir.appendingPathComponent("p.png")
    try writeImage(src, type: .png, w: 200, h: 200, rgba: (0, 1, 0, 1))
    let logoURL = dir.appendingPathComponent("clear.png")
    try writeImage(logoURL, type: .png, w: 50, h: 50, rgba: (0, 0, 0, 0))
    let logo = try ImageLoader.load(logoURL).image
    let r = try Exporter.exportOne(source: src, logo: logo, placement: Placement(preset: .center, scale: 0.5),
                                   outputDir: dir.appendingPathComponent("out"))
    let c = pixel(try ImageLoader.load(r).image, x: 100, y: 100)
    expect(c.g > 200 && c.r < 60, "photo visible under transparent logo \(c)")
}

test("opacity blends the logo with the photo") {
    let dir = try tempDir()
    let src = dir.appendingPathComponent("p.png")
    try writeImage(src, type: .png, w: 200, h: 200, rgba: (0, 0, 1, 1))
    let logoURL = dir.appendingPathComponent("red.png")
    try writeImage(logoURL, type: .png, w: 50, h: 50, rgba: (1, 0, 0, 1))
    let logo = try ImageLoader.load(logoURL).image
    let r = try Exporter.exportOne(source: src, logo: logo,
                                   placement: Placement(preset: .center, scale: 0.5, opacity: 0.5),
                                   outputDir: dir.appendingPathComponent("out"))
    let c = pixel(try ImageLoader.load(r).image, x: 100, y: 100)
    expect((100...155).contains(Int(c.r)) && (100...155).contains(Int(c.b)), "half red, half blue \(c)")
    expect(Placement(preset: .center, opacity: 3).opacity == 1, "opacity clamped")
}

test("folders are scanned top-level only, sorted, de-duplicated") {
    let dir = try tempDir()
    try writeImage(dir.appendingPathComponent("b.png"), type: .png, w: 2, h: 2, rgba: (0, 0, 0, 1))
    try writeImage(dir.appendingPathComponent("a.png"), type: .png, w: 2, h: 2, rgba: (0, 0, 0, 1))
    FileManager.default.createFile(atPath: dir.appendingPathComponent("notes.txt").path, contents: Data())
    let sub = dir.appendingPathComponent("sub")
    try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
    try writeImage(sub.appendingPathComponent("c.png"), type: .png, w: 2, h: 2, rgba: (0, 0, 0, 1))

    let found = ImageLoader.collectImages(from: [dir, dir.appendingPathComponent("a.png")])
    expect(found.map(\.lastPathComponent) == ["a.png", "b.png"], "found \(found.map(\.lastPathComponent))")
}

print("\n\(checks - failures)/\(checks) checks passed")
exit(failures == 0 ? 0 : 1)
