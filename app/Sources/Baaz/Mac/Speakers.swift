// How loud the Mac is, asked and set directly, so that Baaz knows what came of it. A screen on HDMI often
// has no volume that a Mac can set; then these say so instead of pretending.

import AudioToolbox
import CoreAudio

enum Speakers {
    static var level: Float? { read(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, Float32(0)) }

    static func set(level: Float) -> Bool { write(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, Float32(min(1, max(0, level)))) }

    static var isMuted: Bool? { read(kAudioDevicePropertyMute, UInt32(0)).map { $0 != 0 } }

    static func set(muted: Bool) -> Bool { write(kAudioDevicePropertyMute, UInt32(muted ? 1 : 0)) }

    /// Whether some app is playing sound, or has just been.
    static var arePlaying: Bool? { read(kAudioDevicePropertyDeviceIsRunningSomewhere, UInt32(0), scope: kAudioObjectPropertyScopeGlobal).map { $0 != 0 } }

    /// Whether some app is listening, as in a call.
    static var isMicrophoneInUse: Bool {
        guard let device = usual(kAudioHardwarePropertyDefaultInputDevice) else { return false }
        return (read(kAudioDevicePropertyDeviceIsRunningSomewhere, UInt32(0), scope: kAudioObjectPropertyScopeGlobal, of: device) ?? 0) != 0
    }

    private static func usual(_ which: AudioObjectPropertySelector) -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(mSelector: which, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device = AudioObjectID(kAudioObjectUnknown), size = UInt32(MemoryLayout<AudioObjectID>.size)
        let answer = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        return answer == noErr && device != kAudioObjectUnknown ? device : nil
    }

    private static func read<Value: BitwiseCopyable>(_ what: AudioObjectPropertySelector, _ start: Value, scope: AudioObjectPropertyScope = kAudioDevicePropertyScopeOutput, of device: AudioObjectID? = nil) -> Value? {
        guard let device = device ?? usual(kAudioHardwarePropertyDefaultOutputDevice) else { return nil }
        var address = AudioObjectPropertyAddress(mSelector: what, mScope: scope, mElement: kAudioObjectPropertyElementMain)
        var value = start, size = UInt32(MemoryLayout<Value>.size)
        guard AudioObjectHasProperty(device, &address) else { return nil }
        return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    private static func write<Value: BitwiseCopyable>(_ what: AudioObjectPropertySelector, _ value: Value) -> Bool {
        guard let device = usual(kAudioHardwarePropertyDefaultOutputDevice) else { return false }
        var address = AudioObjectPropertyAddress(mSelector: what, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var value = value, canSet = DarwinBoolean(false)
        guard AudioObjectHasProperty(device, &address), AudioObjectIsPropertySettable(device, &address, &canSet) == noErr, canSet.boolValue else { return false }
        return AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Value>.size), &value) == noErr
    }
}
