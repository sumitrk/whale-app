import AppKit
import SwiftUI

/// The Meetings window, built in AppKit so a notification or the menu bar can open it without
/// a SwiftUI view on screen to ask.
@MainActor
final class MeetingsWindowController: NSObject, NSWindowDelegate {
    static let shared = MeetingsWindowController()

    private var window: NSWindow?
    private(set) var isOpen = false

    func show(controller: MeetingsController) {
        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 980, height: 820),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.title = "Meetings"
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.setFrameAutosaveName("WhaleMeetingsWindow")
            let hosting = NSHostingController(rootView: MeetingsRootView().environment(controller))
            // Only the minimum comes from SwiftUI; otherwise the window shrinks to it on open.
            hosting.sizingOptions = .minSize
            window.contentViewController = hosting
            window.setContentSize(NSSize(width: 980, height: 820))
            window.delegate = self
            if !window.setFrameUsingName("WhaleMeetingsWindow") {
                window.center()
            }
            self.window = window
        }
        isOpen = true
        AppActivationPolicy.apply(needsForegroundApp: true)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        isOpen = false
        AppActivationPolicy.apply(needsForegroundApp: AppActivationPolicy.needsForegroundApp)
    }
}
