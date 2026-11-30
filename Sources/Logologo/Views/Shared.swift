import AppKit
import LogologoCore
import SwiftUI

extension CGImage {
    var nsImage: NSImage { NSImage(cgImage: self, size: NSSize(width: width, height: height)) }
}

/// Asynchronously loaded, downsampled image.
struct AsyncThumbnail: View {
    let url: URL
    var maxPixelSize: Int = 256
    var contentMode: ContentMode = .fill

    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: contentMode)
            } else {
                Color.secondary.opacity(0.1)
                ProgressView().controlSize(.small)
            }
        }
        .task(id: url) {
            let url = url, size = maxPixelSize
            let cg = await Task.detached(priority: .utility) { ImageLoader.thumbnail(url, maxPixelSize: size) }.value
            image = cg?.nsImage
        }
    }
}

struct Checkerboard: View {
    var square: CGFloat = 10

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            let cols = Int(ceil(size.width / square)), rows = Int(ceil(size.height / square))
            var path = Path()
            for r in 0..<rows {
                for c in 0..<cols where (r + c).isMultiple(of: 2) {
                    path.addRect(CGRect(x: CGFloat(c) * square, y: CGFloat(r) * square, width: square, height: square))
                }
            }
            ctx.fill(path, with: .color(Color(white: 0.85)))
        }
    }
}

/// Dashed drop area used by the pick steps.
struct DropZone<Content: View>: View {
    var isTargeted: Bool
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                    .foregroundStyle(isTargeted ? Color.accentColor : Color.secondary.opacity(0.4))
            )
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
            )
    }
}
