import AppKit
import LogologoCore
import Observation

enum Step: Int, CaseIterable {
    case images, logo, position, export

    var title: String {
        switch self {
        case .images: "Images"
        case .logo: "Logo"
        case .position: "Position"
        case .export: "Save"
        }
    }
}

@MainActor
@Observable
final class AppState {
    var step: Step = .images

    // Step 1
    var imageURLs: [URL] = []

    // Step 2
    var logoURL: URL?
    var logoImage: CGImage?
    var logoError: String?

    // Step 3
    var placement = Placement(preset: .bottomRight)
    var previewIndex = 0

    // Export
    var customOutputFolder: URL?
    var isExporting = false
    var exportDone = 0
    var exportTotal = 0
    var savedCount = 0
    var failures: [ExportFailure] = []
    var finishedFolder: URL?

    var canGoNext: Bool {
        switch step {
        case .images: !imageURLs.isEmpty
        case .logo: logoImage != nil
        case .position: true
        case .export: false
        }
    }

    func next() {
        guard canGoNext, let s = Step(rawValue: step.rawValue + 1) else { return }
        step = s
    }

    func back() {
        guard !isExporting, let s = Step(rawValue: step.rawValue - 1) else { return }
        if step == .export { finishedFolder = nil }
        step = s
    }

    // MARK: Images

    func addImages(_ urls: [URL]) {
        let all = ImageLoader.collectImages(from: imageURLs + urls)
        imageURLs = all
        previewIndex = min(previewIndex, max(all.count - 1, 0))
    }

    func removeImage(_ url: URL) {
        imageURLs.removeAll { $0 == url }
        previewIndex = min(previewIndex, max(imageURLs.count - 1, 0))
    }

    func clearImages() {
        imageURLs = []
        previewIndex = 0
    }

    // MARK: Logo

    func setLogo(_ url: URL) {
        logoError = nil
        do {
            logoImage = try ImageLoader.load(url).image
            logoURL = url
        } catch {
            logoError = error.localizedDescription
        }
    }

    // MARK: Placement

    func selectPreset(_ preset: Preset) {
        placement = Placement(preset: preset, opacity: placement.opacity)
    }

    func resetPlacement() {
        placement = Placement(preset: placement.preset, opacity: placement.opacity)
    }

    // MARK: Export

    var outputFolder: URL? {
        customOutputFolder ?? Exporter.defaultOutputFolder(for: imageURLs)
    }

    func startExport() {
        guard !isExporting, let logo = logoImage, let folder = outputFolder else { return }
        let sources = imageURLs
        let placement = placement
        isExporting = true
        exportDone = 0
        exportTotal = sources.count
        savedCount = 0
        failures = []
        finishedFolder = nil

        Task.detached(priority: .userInitiated) {
            for src in sources {
                var failure: ExportFailure?
                do {
                    try autoreleasepool {
                        _ = try Exporter.exportOne(source: src, logo: logo, placement: placement, outputDir: folder)
                    }
                } catch {
                    failure = ExportFailure(file: src.lastPathComponent, message: error.localizedDescription)
                }
                let result = failure
                await MainActor.run {
                    let failure = result
                    self.exportDone += 1
                    if let failure { self.failures.append(failure) } else { self.savedCount += 1 }
                }
            }
            await MainActor.run {
                self.isExporting = false
                self.finishedFolder = folder
                self.customOutputFolder = nil
            }
        }
    }

    func startOver() {
        imageURLs = []
        logoURL = nil
        logoImage = nil
        placement = Placement(preset: .bottomRight)
        previewIndex = 0
        customOutputFolder = nil
        finishedFolder = nil
        failures = []
        step = .images
    }
}
