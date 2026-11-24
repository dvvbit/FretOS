import AppKit
import FretOSCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    // Keep running in the menu bar when the window is closed.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard InstallLocation.isTranslocated(bundlePath: Bundle.main.bundlePath) else { return }
        // Running from a hidden temporary copy: it crashes if the original is moved or deleted.
        let alert = NSAlert()
        alert.messageText = "Move FretOS to Applications"
        alert.informativeText = "FretOS is running from your Downloads folder, so macOS is using a temporary copy. "
            + "It can quit unexpectedly if that file is moved or deleted.\n\n"
            + "Drag FretOS into your Applications folder, then open it from there."
        alert.addButton(withTitle: "Open Applications Folder")
        alert.addButton(withTitle: "Keep Using")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications"))
            NSApp.terminate(nil)
        }
    }
}

struct FretOSApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var engine = Engine.shared

    init() {
        Theme.registerFonts()
        MainActor.assumeIsolated { Engine.shared.start() }
    }

    var body: some Scene {
        Window("FretOS", id: "main") {
            RootView().environmentObject(engine)
        }
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)

        MenuBarExtra {
            MenuBarMenu().environmentObject(engine)
        } label: {
            Image(systemName: engine.status == .playing ? "guitars.fill" : "guitars")
        }
    }
}

/// First run shows setup; afterwards the main screen.
struct RootView: View {
    @EnvironmentObject var engine: Engine
    var body: some View {
        if engine.settings.onboarded { MainView() } else { OnboardingView() }
    }
}
