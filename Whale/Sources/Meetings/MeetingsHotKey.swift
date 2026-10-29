import Carbon.HIToolbox

/// ⌘⇧M opens Meetings from any app. The menu item's shortcut only fires while Whale's menu is
/// open, so this registers a system hot key; it needs no Accessibility permission, and the key
/// goes to Whale instead of the front app.
@MainActor
enum MeetingsHotKey {
    private static var hotKey: EventHotKeyRef?
    private static var action: (() -> Void)?

    static func register(_ action: @escaping () -> Void) {
        guard hotKey == nil else { return }
        self.action = action
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            MainActor.assumeIsolated { MeetingsHotKey.action?() }
            return noErr
        }, 1, &type, nil, nil)
        let id = EventHotKeyID(signature: OSType(0x5748_4D54), id: 1) // "WHMT"
        RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(cmdKey | shiftKey), id, GetApplicationEventTarget(), 0, &hotKey)
    }
}
