import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct LogoStepView: View {
    @Environment(AppState.self) private var state
    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Choose your logo or watermark").font(.title2.bold())
                Spacer()
                Button(state.logoImage == nil ? "Choose Logo PNG…" : "Change Logo…", action: choose)
            }
            Text("Use a PNG — transparent areas stay transparent.")
                .font(.callout).foregroundStyle(.secondary)

            DropZone(isTargeted: isTargeted) {
                if let logo = state.logoImage {
                    VStack(spacing: 10) {
                        Image(nsImage: logo.nsImage)
                            .resizable().aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 420, maxHeight: 320)
                            .background(Checkerboard())
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        Text("\(state.logoURL?.lastPathComponent ?? "") · \(logo.width) × \(logo.height) px")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "seal").font(.system(size: 44)).foregroundStyle(.secondary)
                        Text("Drop a PNG here").foregroundStyle(.secondary)
                        Button("Choose…", action: choose)
                    }
                }
            }
            .dropDestination(for: URL.self) { urls, _ in
                guard let url = urls.first(where: { $0.pathExtension.lowercased() == "png" }) else { return false }
                state.setLogo(url)
                return true
            } isTargeted: { isTargeted = $0 }

            if let err = state.logoError {
                Text(err).foregroundStyle(.red)
            }
        }
        .padding(20)
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.png]
        if panel.runModal() == .OK, let url = panel.url { state.setLogo(url) }
    }
}
