import AppKit
import SwiftUI

@main
struct XApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup(id: "main") {
            RootView()
        }
        .defaultSize(width: 1180, height: 780)
        .commands { XCommands() }

        Settings {
            SettingsView()
        }
    }
}

struct XCommands: Commands {
    @ObservedObject private var model = AppModel.shared

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Post") { model.compose() }
                .keyboardShortcut("n", modifiers: [.command, .shift])
        }
        CommandMenu("Go") {
            ForEach(Destination.allCases.filter(\.showsInSidebar)) { destination in
                if let shortcut = destination.shortcut?.first {
                    Button(destination.title) { model.open(destination) }
                        .keyboardShortcut(KeyEquivalent(shortcut), modifiers: .command)
                }
            }
        }
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") {
                UpdateManager.shared.checkForUpdates(nil)
            }
            Button("Open Grok on the Web") { model.openGrokWebsite() }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, HotKeyDelegate {
    private let menuBar = MenuBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = UpdateManager.shared
        HotKeyManager.shared.delegate = self
        HotKeyManager.shared.setup()
        menuBar.install()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { focus() }
        return true
    }

    func hotKeyTriggered() { focus() }

    private func focus() {
        NSApp.activate()
        let window = NSApp.windows.first { $0.canBecomeMain && !$0.isKind(of: NSPanel.self) }
        window?.makeKeyAndOrderFront(nil)
    }
}
