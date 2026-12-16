import AppKit
import SwiftUI

@main
struct KeycapApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @StateObject private var store: RemapStore

    init() {
        let store = RemapStore()
        _store = StateObject(wrappedValue: store)
        AppDelegate.sharedOnTerminate = { [weak store] in
            store?.clearOnQuit()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            PanelView(store: store)
        } label: {
            MenuBarLabel(isActive: store.activeRuleCount > 0)
        }
        .menuBarExtraStyle(.window)
    }
}

private struct MenuBarLabel: View {
    let isActive: Bool

    var body: some View {
        if isActive {
            Image(systemName: "arrow.left.square.fill")
        } else if let dimmed = Self.dimmedTemplateIcon(symbolName: "arrow.left.square", alpha: 0.45) {
            Image(nsImage: dimmed)
        } else {
            Image(systemName: "arrow.left.square")
        }
    }

    private static func dimmedTemplateIcon(symbolName: String, alpha: CGFloat) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        guard let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        else {
            return nil
        }

        let rendered = NSImage(size: symbol.size, flipped: false) { rect in
            symbol.draw(in: rect, from: .zero, operation: .sourceOver, fraction: alpha)
            return true
        }
        rendered.isTemplate = true
        return rendered
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static var sharedOnTerminate: (() -> Void)?

    func applicationWillTerminate(_ notification: Notification) {
        Self.sharedOnTerminate?()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        let alert = NSAlert()
        alert.messageText = String(localized: "Keycap is running in the menu bar")
        alert.informativeText = String(localized: "Click the arrow icon in the menu bar to manage your key remappings.")
        alert.addButton(withTitle: String(localized: "OK"))
        alert.addButton(withTitle: String(localized: "Quit Keycap"))
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertSecondButtonReturn {
            NSApp.terminate(nil)
        }
        return false
    }
}
