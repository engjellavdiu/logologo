import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Needed when launched as a bare binary via `swift run` (no .app bundle).
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct LogologoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var state = AppState()

    var body: some Scene {
        WindowGroup("Logologo") {
            ContentView()
                .environment(state)
                .frame(minWidth: 900, minHeight: 640)
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Logologo") { showAbout() }
            }
            CommandGroup(replacing: .help) {
                Link("Logologo on GitHub", destination: Credits.repoURL)
            }
        }
    }

    private func showAbout() {
        NSApp.orderFrontStandardAboutPanel(options: [.credits: Credits.attributed])
        NSApp.activate(ignoringOtherApps: true)
    }
}

enum Credits {
    static let author = "Engjell Avdiu"
    static let email = "engjellavdiu01@gmail.com"
    static let repoURL = URL(string: "https://github.com/engjellavdiu/logologo")!

    static var attributed: NSAttributedString {
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        center.paragraphSpacing = 2
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: center,
        ]
        let s = NSMutableAttributedString(string: "Made by \(author)\n", attributes: base)
        s.addAttributes([.font: NSFont.systemFont(ofSize: 11, weight: .semibold)],
                        range: NSRange(location: 8, length: author.count))
        var link = base
        link[.link] = URL(string: "mailto:\(email)")!
        s.append(NSAttributedString(string: "\(email)\n", attributes: link))
        link[.link] = repoURL
        s.append(NSAttributedString(string: repoURL.absoluteString.replacingOccurrences(of: "https://", with: ""),
                                    attributes: link))
        return s
    }
}
