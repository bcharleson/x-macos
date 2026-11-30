import AppKit

/// Menu bar extra. The image is a template so it follows the menu bar appearance.
final class MenuBarController: NSObject {
    private var statusItem: NSStatusItem?
    private var defaultsObserver: NSObjectProtocol?

    func install() {
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refresh()
        }
        refresh()
    }

    func refresh() {
        if menuBarEnabled {
            show()
        } else {
            hide()
        }
    }

    private var menuBarEnabled: Bool {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: LegacyInstall.menuBarKey) == nil { return true }
        return defaults.bool(forKey: LegacyInstall.menuBarKey)
    }

    private func show() {
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = Self.templateImage()
        image.isTemplate = true
        item.button?.image = image
        item.button?.imageScaling = .scaleProportionallyDown
        item.menu = makeMenu()
        statusItem = item
    }

    private func hide() {
        guard let statusItem else { return }
        NSStatusBar.system.removeStatusItem(statusItem)
        self.statusItem = nil
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(item("Open X", action: #selector(openWindow)))
        menu.addItem(item("New Post", action: #selector(compose)))
        menu.addItem(.separator())
        menu.addItem(item("Home", action: #selector(openHome)))
        menu.addItem(item("Notifications", action: #selector(openNotifications)))
        menu.addItem(item("Messages", action: #selector(openMessages)))
        menu.addItem(.separator())
        menu.addItem(item("Check for Updates…", action: #selector(checkForUpdates)))
        menu.addItem(item("Settings…", action: #selector(openSettings), key: ",", modifiers: [.command]))
        menu.addItem(.separator())
        menu.addItem(item("Quit", action: #selector(quit), key: "q", modifiers: [.command]))
        return menu
    }

    private func item(
        _ title: String,
        action: Selector,
        key: String = "",
        modifiers: NSEvent.ModifierFlags = []
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = self
        return item
    }

    @objc private func openWindow() { focusMainWindow() }
    @objc private func compose() {
        focusMainWindow()
        Task { @MainActor in AppModel.shared.compose() }
    }
    @objc private func openHome() { open(.home) }
    @objc private func openNotifications() { open(.notifications) }
    @objc private func openMessages() { open(.messages) }

    @objc private func checkForUpdates() {
        UpdateManager.shared.checkForUpdates(nil)
    }

    @objc private func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    @objc private func quit() { NSApp.terminate(nil) }

    private func open(_ destination: Destination) {
        focusMainWindow()
        Task { @MainActor in AppModel.shared.open(destination) }
    }

    private func focusMainWindow() {
        NSApp.activate()
        let window = NSApp.windows.first { $0.canBecomeMain && !$0.isKind(of: NSPanel.self) }
        window?.makeKeyAndOrderFront(nil)
    }

    static func templateImage() -> NSImage {
        let size = NSSize(width: 16, height: 16)
        return NSImage(size: size, flipped: false) { rect in
            NSColor.black.setStroke()
            let inset = rect.insetBy(dx: 2.5, dy: 2.5)
            let path = NSBezierPath()
            path.lineWidth = 2.2
            path.lineCapStyle = .square
            path.move(to: NSPoint(x: inset.minX, y: inset.minY))
            path.line(to: NSPoint(x: inset.maxX, y: inset.maxY))
            path.move(to: NSPoint(x: inset.minX, y: inset.maxY))
            path.line(to: NSPoint(x: inset.maxX, y: inset.minY))
            path.stroke()
            return true
        }
    }
}
