import SwiftUI
import AppKit

@main
struct MenuBarBrowserApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            EmptyView()
        }
        .defaultSize(width: 0, height: 0)
        .windowStyle(.hiddenTitleBar)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?
    var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBarController = MenuBarController()
        setupKeyboardShortcuts()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }

    private func setupKeyboardShortcuts() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard event.modifierFlags.contains(.command),
                  let key = event.charactersIgnoringModifiers else {
                return event
            }

            switch key {
            case ",":
                self?.openSettingsInPopover()
                return nil
            case "r":
                self?.refreshWebView()
                return nil
            default:
                return event
            }
        }
    }

    private func refreshWebView() {
        menuBarController?.refreshPage()
    }

    private func openSettingsInPopover() {
        MenuBarController.shared?.openPopoverWithSettings()
    }
}
