// ⌥Space, from anywhere: when it goes down and when it comes up. Carbon's hot keys need no permission,
// unlike an event tap.

import Carbon.HIToolbox

@MainActor final class HotKey {
    private var key: EventHotKeyRef?, handler: EventHandlerRef?
    private let pressed: @MainActor () -> Void, released: @MainActor () -> Void
    private let watch = HoldWatch()
    private var isDown = false

    init?(pressed: @escaping @MainActor () -> Void, released: @escaping @MainActor () -> Void) {
        self.pressed = pressed
        self.released = released
        let kinds = [kEventHotKeyPressed, kEventHotKeyReleased].map { EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0)) }
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, event, me in
            guard let me else { return noErr }
            let hotKey = Unmanaged<HotKey>.fromOpaque(me).takeUnretainedValue()
            let isDown = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            MainActor.assumeIsolated { isDown ? hotKey.down() : hotKey.up() }
            return noErr
        }, kinds.count, kinds, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard installed == noErr else { return nil }
        let id = EventHotKeyID(signature: 0x4241_415A, id: 1)  // "BAAZ"
        guard RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), id, GetApplicationEventTarget(), 0, &key) == noErr else {
            RemoveEventHandler(handler)
            return nil
        }
    }

    private func down() {
        guard !isDown else { return }
        isDown = true
        watch.start { [weak self] in
            Diary.note("voice: the key came up unnoticed")
            self?.up()
        }
        pressed()
    }

    private func up() {
        guard isDown else { return }
        isDown = false
        watch.stop()
        released()
    }
}
