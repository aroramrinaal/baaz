// ⌥Space, from anywhere. Carbon's hot keys need no permission, unlike an event tap.

import Carbon.HIToolbox

@MainActor final class HotKey {
    private var key: EventHotKeyRef?, handler: EventHandlerRef?
    private let pressed: @MainActor () -> Void

    init?(_ pressed: @escaping @MainActor () -> Void) {
        self.pressed = pressed
        var kind = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
            guard let me else { return noErr }
            let hotKey = Unmanaged<HotKey>.fromOpaque(me).takeUnretainedValue()
            MainActor.assumeIsolated { hotKey.pressed() }
            return noErr
        }, 1, &kind, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard installed == noErr else { return nil }
        let id = EventHotKeyID(signature: 0x4241_415A, id: 1)  // "BAAZ"
        guard RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), id, GetApplicationEventTarget(), 0, &key) == noErr else {
            RemoveEventHandler(handler)
            return nil
        }
    }
}
