import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum ExportError: LocalizedError {
    case wouldOverwriteSource(URL)
    case writeFailed(URL)

    public var errorDescription: String? {
        switch self {
        case .wouldOverwriteSource(let url): "Refused to write over the original “\(url.lastPathComponent)”."
        case .writeFailed(let url): "Could not write “\(url.lastPathComponent)”."
        }
    }
}

public struct ExportFailure: Identifiable, Sendable {
    public let id = UUID()
    public let file: String
    public let message: String

    public init(file: String, message: String) {
        self.file = file
        self.message = message
    }
}

public enum Exporter {
    public static let folderName = "logologo"

    /// `<parent of first source>/logologo`, or `logologo 2`, `logologo 3`… if that already exists.
    public static func defaultOutputFolder(for sources: [URL]) -> URL? {
        guard let first = sources.first else { return nil }
        let parent = first.deletingLastPathComponent()
        let fm = FileManager.default
        var candidate = parent.appendingPathComponent(folderName, isDirectory: true)
        var n = 2
        while fm.fileExists(atPath: candidate.path) {
            candidate = parent.appendingPathComponent("\(folderName) \(n)", isDirectory: true)
            n += 1
        }
        return candidate
    }

    /// A URL in `dir` named `base.ext`, or `base (2).ext`… that does not exist yet.
    public static func uniqueURL(in dir: URL, base: String, ext: String) -> URL {
        let fm = FileManager.default
        var url = dir.appendingPathComponent(base).appendingPathExtension(ext)
        var n = 2
        while fm.fileExists(atPath: url.path) {
            url = dir.appendingPathComponent("\(base) (\(n))").appendingPathExtension(ext)
            n += 1
        }
        return url
    }

    static func isSameFile(_ a: URL, _ b: URL) -> Bool {
        a.standardizedFileURL.resolvingSymlinksInPath().path
            == b.standardizedFileURL.resolvingSymlinksInPath().path
    }

    /// Output type and extension: keep the source format when ImageIO can write it, else PNG.
    static func outputFormat(sourceType: String?, sourceURL: URL) -> (type: String, ext: String) {
        let writable = (CGImageDestinationCopyTypeIdentifiers() as? [String]) ?? []
        if let t = sourceType, writable.contains(t), t != UTType.gif.identifier {
            return (t, sourceURL.pathExtension)
        }
        return (UTType.png.identifier, "png")
    }

    /// Renders one source and writes the copy into `outputDir`. Never touches the source file.
    @discardableResult
    public static func exportOne(source: URL, logo: CGImage, placement: Placement, outputDir: URL) throws -> URL {
        let loaded = try ImageLoader.load(source)
        let rendered = try Renderer.render(image: loaded.image, logo: logo, placement: placement)

        let fm = FileManager.default
        try fm.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let format = outputFormat(sourceType: loaded.typeIdentifier, sourceURL: source)
        let base = source.deletingPathExtension().lastPathComponent
        let dest = uniqueURL(in: outputDir, base: base, ext: format.ext)
        guard !isSameFile(dest, source) else { throw ExportError.wouldOverwriteSource(source) }

        var props = loaded.properties
        props[kCGImagePropertyOrientation] = 1
        props[kCGImagePropertyPixelWidth] = nil
        props[kCGImagePropertyPixelHeight] = nil
        if var tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            tiff[kCGImagePropertyTIFFOrientation] = 1
            props[kCGImagePropertyTIFFDictionary] = tiff
        }
        if var exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            exif[kCGImagePropertyExifPixelXDimension] = rendered.width
            exif[kCGImagePropertyExifPixelYDimension] = rendered.height
            props[kCGImagePropertyExifDictionary] = exif
        }
        props[kCGImageDestinationLossyCompressionQuality] = 0.95

        let tmp = outputDir.appendingPathComponent(".logologo-\(UUID().uuidString).\(format.ext)")
        guard let d = CGImageDestinationCreateWithURL(tmp as CFURL, format.type as CFString, 1, nil) else {
            throw ExportError.writeFailed(dest)
        }
        CGImageDestinationAddImage(d, rendered, props as CFDictionary)
        guard CGImageDestinationFinalize(d) else {
            try? fm.removeItem(at: tmp)
            throw ExportError.writeFailed(dest)
        }
        do {
            // moveItem fails if `dest` exists, so nothing is ever replaced.
            try fm.moveItem(at: tmp, to: dest)
        } catch {
            try? fm.removeItem(at: tmp)
            throw error
        }
        return dest
    }
}
