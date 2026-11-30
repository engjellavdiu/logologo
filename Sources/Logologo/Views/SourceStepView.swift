import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct SourceStepView: View {
    @Environment(AppState.self) private var state
    @State private var isTargeted = false

    private let columns = [GridItem(.adaptive(minimum: 110, maximum: 140), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Choose the images to stamp").font(.title2.bold())
                Spacer()
                if !state.imageURLs.isEmpty {
                    Text("\(state.imageURLs.count) image\(state.imageURLs.count == 1 ? "" : "s")")
                        .foregroundStyle(.secondary)
                    Button("Clear") { state.clearImages() }
                }
                Button("Choose Images or Folder…", action: choose)
            }
            Text("Originals are never changed — Logologo always saves copies.")
                .font(.callout).foregroundStyle(.secondary)

            DropZone(isTargeted: isTargeted) {
                if state.imageURLs.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "photo.on.rectangle.angled").font(.system(size: 44))
                            .foregroundStyle(.secondary)
                        Text("Drop images or a folder here").foregroundStyle(.secondary)
                        Button("Choose…", action: choose)
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(state.imageURLs, id: \.self) { url in
                                ImageTile(url: url) { state.removeImage(url) }
                            }
                        }
                        .padding(12)
                    }
                }
            }
            .dropDestination(for: URL.self) { urls, _ in
                state.addImages(urls)
                return true
            } isTargeted: { isTargeted = $0 }
        }
        .padding(20)
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.image, .folder]
        panel.prompt = "Add"
        if panel.runModal() == .OK { state.addImages(panel.urls) }
    }
}

private struct ImageTile: View {
    let url: URL
    let onRemove: () -> Void
    @State private var hovering = false

    var body: some View {
        VStack(spacing: 4) {
            AsyncThumbnail(url: url, maxPixelSize: 280)
                .frame(height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(alignment: .topTrailing) {
                    if hovering {
                        Button(action: onRemove) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, .black.opacity(0.6))
                        }
                        .buttonStyle(.plain)
                        .padding(4)
                    }
                }
            Text(url.lastPathComponent)
                .font(.caption).lineLimit(1).truncationMode(.middle)
                .foregroundStyle(.secondary)
        }
        .onHover { hovering = $0 }
        .help(url.path)
    }
}
