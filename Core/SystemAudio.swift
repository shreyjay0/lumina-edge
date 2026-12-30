import AudioToolbox
import CoreAudio
import Foundation

protocol AudioSource: AnyObject {
    func start(on queue: DispatchQueue, receive: @escaping ([Float], Double) -> Void) throws
    func stop()
}

/// A private tap-only device. No hardware inputs or display streams.
final class SystemAudio: AudioSource {
    private var tap: AudioObjectID = 0
    private var device: AudioObjectID = 0
    private var io: AudioDeviceIOProcID?
    private let ioQueue = DispatchQueue(label: "lumina.tap", qos: .userInteractive)

    private func check(_ status: OSStatus, _ operation: String) throws {
        guard status == noErr else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status),
                          userInfo: [NSLocalizedDescriptionKey: "\(operation) failed (Core Audio \(status))."])
        }
    }

    func start(on queue: DispatchQueue, receive: @escaping ([Float], Double) -> Void) throws {
        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        description.name = "Lumina Edge"
        description.isPrivate = true
        description.muteBehavior = .unmuted
        try check(AudioHardwareCreateProcessTap(description, &tap), "Creating the system mix")

        var address = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var format = AudioStreamBasicDescription()
        var bytes = UInt32(MemoryLayout.size(ofValue: format))
        try check(AudioObjectGetPropertyData(tap, &address, 0, nil, &bytes, &format), "Reading the mix format")
        guard format.mFormatID == kAudioFormatLinearPCM, format.mBitsPerChannel == 32,
              format.mFormatFlags & kAudioFormatFlagIsFloat != 0, format.mSampleRate > 0 else {
            throw NSError(domain: "Lumina", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unsupported output audio format."])
        }
        let rate = format.mSampleRate
        let subTap: [String: Any] = [
            kAudioSubTapUIDKey: description.uuid.uuidString,
            kAudioSubTapDriftCompensationKey: true
        ]
        let properties: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Lumina Edge Mix",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [subTap]
        ]
        try check(AudioHardwareCreateAggregateDevice(properties as CFDictionary, &device), "Connecting the audio tap")
        // Only copy complete windows on the I/O queue. Drop stale work under load.
        let slots = DispatchSemaphore(value: 3)
        let window = AudioWindow()
        let result = AudioDeviceCreateIOProcIDWithBlock(&io, device, ioQueue) { _, input, _, _, _ in
            let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
            guard let first = buffers.first, let data = first.mData else { return }
            let stride = max(1, Int(first.mNumberChannels))
            let count = Int(first.mDataByteSize) / MemoryLayout<Float>.stride / stride
            let left = data.assumingMemoryBound(to: Float.self)
            var right = left
            if stride > 1 {
                right = left.advanced(by: 1)
            } else if buffers.count > 1, buffers[1].mDataByteSize >= first.mDataByteSize,
                      let second = buffers[1].mData {
                right = second.assumingMemoryBound(to: Float.self)
            }
            window.consume(left, right, stride: stride, count: count) { samples in
                guard slots.wait(timeout: .now()) == .success else { return }
                queue.async {
                    defer { slots.signal() }
                    receive(samples, rate)
                }
            }
        }
        try check(result, "Registering audio input")
        try check(AudioDeviceStart(device, io), "Starting system audio")
    }

    func stop() {
        if let io = io {
            AudioDeviceStop(device, io)
            AudioDeviceDestroyIOProcID(device, io)
            self.io = nil
        }
        if device != 0 { AudioHardwareDestroyAggregateDevice(device); device = 0 }
        if tap != 0 { AudioHardwareDestroyProcessTap(tap); tap = 0 }
    }

    deinit { stop() }
}
