import AppKit
import SwiftUI

struct ExportView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(spacing: 20) {
            if let folder = state.finishedFolder {
                finished(folder)
            } else if state.isExporting {
                VStack(spacing: 12) {
                    Text("Saving copies…").font(.title2.bold())
                    ProgressView(value: Double(state.exportDone), total: Double(max(state.exportTotal, 1)))
                        .frame(width: 420)
                    Text("\(state.exportDone) of \(state.exportTotal)")
                        .monospacedDigit().foregroundStyle(.secondary)
                }
            } else {
                ready
            }
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var ready: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.and.arrow.down.on.square").font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("Ready to save \(state.imageURLs.count) cop\(state.imageURLs.count == 1 ? "y" : "ies")")
                .font(.title2.bold())
            Text("Your original images will not be changed.").foregroundStyle(.secondary)

            HStack {
                Image(systemName: "folder")
                Text(state.outputFolder?.path ?? "—")
                    .lineLimit(1).truncationMode(.head)
                    .textSelection(.enabled)
                Button("Change…", action: chooseFolder)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.08)))
            .frame(maxWidth: 640)

            Button("Save Copies") { state.startExport() }
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
    }

    private func finished(_ folder: URL) -> some View {
        VStack(spacing: 14) {
            Image(systemName: state.failures.isEmpty ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 44))
                .foregroundStyle(state.failures.isEmpty ? .green : .orange)
            Text("\(state.savedCount) saved, \(state.failures.count) failed").font(.title2.bold())
            Text(folder.path).foregroundStyle(.secondary).textSelection(.enabled)

            if !state.failures.isEmpty {
                List(state.failures) { f in
                    VStack(alignment: .leading) {
                        Text(f.file).bold()
                        Text(f.message).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: 560, maxHeight: 180)
            }

            HStack {
                Button("Show in Finder") { NSWorkspace.shared.open(folder) }
                Button("Start Over") { state.startOver() }
            }
            .controlSize(.large)
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Save Here"
        if panel.runModal() == .OK, let url = panel.url { state.customOutputFolder = url }
    }
}
