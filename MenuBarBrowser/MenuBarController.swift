import AppKit
import SwiftUI

class MenuBarController: NSObject {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var webViewController: WebViewController!

    static weak var shared: MenuBarController?

    private static let minPopoverSize: CGFloat = 300

    override init() {
        super.init()
        MenuBarController.shared = self

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.isVisible = true

        if let button = statusItem.button {
            configureStatusBarButton(button)
        }

        popover = NSPopover()
        popover.contentSize = calculatePopoverSize()
        popover.behavior = .transient
        popover.appearance = nil

        webViewController = WebViewController()
        popover.contentViewController = webViewController
    }

    private func configureStatusBarButton(_ button: NSStatusBarButton) {
        if let image = NSImage(named: "MenubarIcon") {
            image.isTemplate = true
            button.image = image
        }
        button.action = #selector(togglePopover)
        button.target = self
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func calculatePopoverSize() -> NSSize {
        let width = UserDefaults.standard.double(forKey: Constants.UserDefaults.popoverWidth)
        let height = UserDefaults.standard.double(forKey: Constants.UserDefaults.popoverHeight)
        let popoverWidth = max(width > 0 ? width : Constants.Defaults.width, Self.minPopoverSize)
        let popoverHeight = max(height > 0 ? height : Constants.Defaults.height, Self.minPopoverSize)
        return NSSize(width: popoverWidth, height: popoverHeight)
    }

    @objc func togglePopover(_ sender: Any?) {
        guard let button = statusItem.button else { return }

        if let event = NSApp.currentEvent, event.type == .rightMouseUp {
            showMenu()
            return
        }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            openPopover(relativeTo: button)
        }
    }

    private func openPopover(relativeTo button: NSStatusBarButton) {
        popover.contentSize = calculatePopoverSize()

        if UserDefaults.standard.bool(forKey: Constants.UserDefaults.refreshOnOpen) {
            webViewController.refreshPage()
        }

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func showMenu() {
        let menu = NSMenu()

        menu.addItem(createMenuItem(
            title: NSLocalizedString("Open Browser", comment: ""),
            action: #selector(showPopover),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(createMenuItem(
            title: NSLocalizedString("Settings...", comment: ""),
            action: #selector(openPopoverWithSettings),
            keyEquivalent: ","
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(createMenuItem(
            title: NSLocalizedString("Quit", comment: ""),
            action: #selector(quit),
            keyEquivalent: "q"
        ))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func createMenuItem(title: String, action: Selector, keyEquivalent: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: keyEquivalent)
        item.target = self
        return item
    }

    @objc private func showPopover() {
        guard let button = statusItem.button else { return }
        openPopover(relativeTo: button)
    }

    @objc func openPopoverWithSettings() {
        guard let button = statusItem.button else { return }

        if !popover.isShown {
            openPopover(relativeTo: button)
        }

        webViewController.openSettings()
    }

    @objc func refreshPage() {
        webViewController.refreshPage()
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
