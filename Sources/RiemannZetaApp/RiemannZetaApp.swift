import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var screenshotWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let idx = CommandLine.arguments.firstIndex(of: "--export-screenshots"),
           idx + 1 < CommandLine.arguments.count {
            let outputDir = CommandLine.arguments[idx + 1]
            NSApplication.shared.setActivationPolicy(.accessory)
            Task { @MainActor in
                await exportScreenshots(to: outputDir)
                NSApplication.shared.terminate(nil)
            }
            return
        }

        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func exportScreenshots(to directoryPath: String) async {
        let dirURL = URL(fileURLWithPath: directoryPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)

        let size = NSSize(width: 1180, height: 740)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Riemann Zeta Explorer"
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = .windowBackgroundColor
        self.screenshotWindow = window

        let specs: [(GraphMode, String, UInt64)] = [
            (.criticalLine, "critical-line.png", 500_000_000),
            (.domainColoring, "domain-coloring.png", 1_500_000_000),
            (.spiral, "critical-spiral.png", 500_000_000),
            (.realAxis, "real-axis.png", 500_000_000)
        ]

        for (mode, filename, waitNanos) in specs {
            let hostingView = NSHostingView(
                rootView: ContentView(initialMode: mode)
                    .frame(width: size.width, height: size.height)
                    .preferredColorScheme(.dark)
            )
            hostingView.frame = NSRect(origin: .zero, size: size)
            window.contentView = hostingView
            window.orderBack(nil)
            hostingView.layoutSubtreeIfNeeded()
            window.displayIfNeeded()

            try? await Task.sleep(nanoseconds: waitNanos)

            hostingView.layoutSubtreeIfNeeded()
            window.displayIfNeeded()

            if let rep = hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds) {
                hostingView.cacheDisplay(in: hostingView.bounds, to: rep)
                if let pngData = rep.representation(using: .png, properties: [:]) {
                    let outURL = dirURL.appendingPathComponent(filename)
                    try? pngData.write(to: outURL)
                }
            }
        }
    }
}

@main
struct RiemannZetaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup("Riemann Zeta Explorer") {
            ContentView()
                .frame(minWidth: 960, minHeight: 640)
        }
        .defaultSize(width: 1180, height: 760)
    }
}
