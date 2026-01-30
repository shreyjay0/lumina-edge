import Foundation
import AVFoundation

class AudioCapturePrototype {
    private let engine = AVAudioEngine()
    private let inputNode: AVAudioInputNode
    
    init() {
        self.inputNode = engine.inputNode
    }
    
    func start() throws {
        let format = inputNode.inputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, time in
            self.analyze(buffer: buffer)
        }
        
        try engine.start()
        print("🎙 Audio Engine started. Speak into the mic to see volume intensity...")
    }
    
    private func analyze(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = UInt32(buffer.frameLength)
        
        var rms: Float = 0
        for i in 0..<Int(frameLength) {
            rms += channelData[i] * channelData[i]
        }
        rms = sqrt(rms / Float(frameLength))
        
        let db = 20 * log10(rms + Float.leastNormalMagnitude)
        
        let barCount = Int(max(0, (db + 60) / 2)) // Roughly map -60dB -> 0 to 0 -> 30 bars
        let bar = String(repeating: "█", count: barCount)
        print("\rVolume: [\(bar.padding(toLength: 30, withPad: " ", startingAt: 0))] \(Int(db)) dB", terminator: "")
        fflush(stdout)
    }
}

let prototype = AudioCapturePrototype()
do {
    try prototype.start()
    RunLoop.current.run()
} catch {
    print("Failed to start audio engine: \(error)")
}
