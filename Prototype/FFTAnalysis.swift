import Foundation
import AVFoundation
import Accelerate

class FFTPrototype {
    private let engine = AVAudioEngine()
    private let inputNode: AVAudioInputNode
    private let fftSize = 1024
    private lazy var fftSetup = vDSP_DFT_zop_CreateSetup(nil, vDSP_Length(fftSize), .FORWARD)
    
    init() {
        self.inputNode = engine.inputNode
    }
    
    func start() throws {
        let format = inputNode.inputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: AVAudioFrameCount(fftSize), format: format) { buffer, time in
            self.analyzeFFT(buffer: buffer)
        }
        
        try engine.start()
        print("🎵 FFT Prototype started. Singing or making noise will show frequency bands...")
    }
    
    private func analyzeFFT(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        
        var realIn = Array(UnsafeBufferPointer(start: channelData, count: fftSize))
        var imagIn = [Float](repeating: 0, count: fftSize)
        var realOut = [Float](repeating: 0, count: fftSize)
        var imagOut = [Float](repeating: 0, count: fftSize)
        
        vDSP_DFT_Execute(fftSetup!, realIn, imagIn, &realOut, &imagOut)
        
        var magnitudes = [Float](repeating: 0, count: fftSize / 2)
        for i in 0..<fftSize/2 {
            magnitudes[i] = sqrt(realOut[i]*realOut[i] + imagOut[i]*imagOut[i])
        }
        
        let bassRange = 0...5    // ~0-250Hz
        // Bin size = 44100 / 1024 ≈ 43Hz
        let bassRange = 0...5    // ~0-250Hz
        let midRange  = 6...100  // ~250Hz-4.3kHz
        let highRange = 101...256 // ~4.3kHz-11kHz
        
        let bass = magnitudes[bassRange].reduce(0, +) / Float(bassRange.count)
        let mid  = magnitudes[midRange].reduce(0, +) / Float(midRange.count)
        let high = magnitudes[highRange].reduce(0, +) / Float(highRange.count)
        
        self.visualize(bass: bass, mid: mid, high: high)
    }
    
    private func visualize(bass: Float, mid: Float, high: Float) {
        func bar(_ val: Float, scale: Float = 2.0) -> String {
            let count = Int(min(20, val * scale))
            return String(repeating: "█", count: count).padding(toLength: 20, withPad: " ", startingAt: 0)
        }
        
        print("\rBass: [\(bar(bass, scale: 0.5))] Mid: [\(bar(mid, scale: 5.0))] High: [\(bar(high, scale: 10.0))]", terminator: "")
        fflush(stdout)
    }
}

let prototype = FFTPrototype()
do {
    try prototype.start()
    RunLoop.current.run()
} catch {
    print("FFT Error: \(error)")
}
