import Foundation
import ScreenCaptureKit
import AVFoundation
import Accelerate

class AudioAnalyzer: NSObject, SCStreamOutput {
    private let state: VisualizerState
    private var stream: SCStream?
    private let fftSize = 1024
    private lazy var fftSetup = vDSP_DFT_zop_CreateSetup(nil, vDSP_Length(fftSize), .FORWARD)
    
    // Reuse scratch storage on the serial capture queue only.
    private let queue = DispatchQueue(label: "lumina.audio", qos: .userInteractive)
    private var pcmBufferCache: AVAudioPCMBuffer?
    private lazy var realIn = [Float](repeating: 0, count: fftSize)
    private lazy var imagIn = [Float](repeating: 0, count: fftSize)
    private lazy var realOut = [Float](repeating: 0, count: fftSize)
    private lazy var imagOut = [Float](repeating: 0, count: fftSize)
    private lazy var magnitudes = [Float](repeating: 0, count: fftSize / 2)
    private lazy var bandRanges: [Range<Int>] = {
        let bins = self.fftSize / 2
        return (0..<32).map { i in
            let start = i * i * bins / 1024
            let end = (i + 1) * (i + 1) * bins / 1024
            return start..<max(start + 1, end)
        }
    }()

    private var lastBassEnergy: Float = 0
    private var beatThreshold: Float = 0.15
    private var energyHistory: [Float] = []
    private let historySize = 43
    private var idleTimer: Timer?
    private var lastAudioTime: Date = Date()
    
    init(state: VisualizerState) {
        self.state = state
        super.init()
    }
    
    deinit {
        stop()
        if let setup = fftSetup {
            vDSP_DFT_DestroySetup(setup)
        }
    }
    
    func start() {
        startIdleTimer()
        
        SCShareableContent.getWithCompletionHandler { [weak self] content, error in
            guard let self = self, let content = content, error == nil else {
                return
            }
            
            guard let display = content.displays.first else {
                return
            }
            
            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.width = 1
            config.height = 1
            config.minimumFrameInterval = CMTime(value: 1, timescale: 1)
            config.capturesAudio = true
            config.sampleRate = 48000
            config.channelCount = 2
            config.excludesCurrentProcessAudio = true
            
            self.stream = SCStream(filter: filter, configuration: config, delegate: nil)
            
            do {
                try self.stream?.addStreamOutput(self, type: .audio, sampleHandlerQueue: self.queue)
                self.stream?.startCapture { error in
                }
            } catch {
            }
        }
    }
    
    private func startIdleTimer() {
        DispatchQueue.main.async {
            self.idleTimer = Timer.scheduledTimer(withTimeInterval: 0.033, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                let timeSinceAudio = Date().timeIntervalSince(self.lastAudioTime)
                if timeSinceAudio > 0.5 {
                    self.generateIdleData()
                }
            }
        }
    }
    
    private func generateIdleData() {
        // if state.audioReactiveMode == .onlyWithAudio { return }
        
        let time = Date().timeIntervalSinceReferenceDate
        let baseWave = Float(sin(time * 2.0) * 0.3 + 0.35)
        let bassWave = Float(sin(time * 1.5) * 0.2 + 0.3)
        let midWave = Float(sin(time * 2.5 + 1.0) * 0.15 + 0.25)
        let highWave = Float(sin(time * 3.5 + 2.0) * 0.1 + 0.2)
        
        var bands = [Float](repeating: 0, count: 32)
        for i in 0..<32 {
            bands[i] = Float(sin(time * Double(1 + i) * 0.3 + Double(i) * 0.5) * 0.3 + 0.35)
        }
        
        DispatchQueue.main.async {
            self.state.bassLevel = self.state.bassLevel * 0.9 + bassWave * 0.1
            self.state.midLevel = self.state.midLevel * 0.9 + midWave * 0.1
            self.state.highLevel = self.state.highLevel * 0.9 + highWave * 0.1
            self.state.audioIntensity = baseWave
            self.state.smoothedIntensity = self.state.smoothedIntensity * 0.9 + baseWave * 0.1
            self.state.frequencyData = bands
            self.state.beatDetected = false
        }
    }
    
    func stop() {
        idleTimer?.invalidate()
        idleTimer = nil
        stream?.stopCapture { _ in }
        stream = nil
    }
    
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }
        guard let pcmBuffer = self.pcmBuffer(from: sampleBuffer) else { return }
        self.process(buffer: pcmBuffer)
    }
    
    private func pcmBuffer(from sampleBuffer: CMSampleBuffer) -> AVAudioPCMBuffer? {
        guard let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer) else { return nil }
        let format: AVAudioFormat? = AVAudioFormat(cmAudioFormatDescription: formatDescription)
        guard let audioFormat = format, audioFormat.commonFormat == .pcmFormatFloat32 else { return nil }
        
        let frameCount = AVAudioFrameCount(CMSampleBufferGetNumSamples(sampleBuffer))
        if pcmBufferCache?.format != audioFormat || (pcmBufferCache?.frameCapacity ?? 0) < frameCount {
            pcmBufferCache = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: max(frameCount, AVAudioFrameCount(fftSize)))
        }
        guard let buffer = pcmBufferCache else { return nil }
        buffer.frameLength = frameCount
        
        guard CMSampleBufferCopyPCMDataIntoAudioBufferList(sampleBuffer, at: 0, frameCount: Int32(frameCount),
                                                          into: buffer.mutableAudioBufferList) == noErr else { return nil }
        return buffer
    }
    
    private func process(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let count = min(Int(buffer.frameLength), fftSize)
        
        guard count > 0 else { return }
        realIn.withUnsafeMutableBufferPointer { samples in
            guard let base = samples.baseAddress else { return }
            base.update(from: channelData, count: count)
            if count < samples.count {
                base.advanced(by: count).update(repeating: 0, count: samples.count - count)
            }
        }
        guard let setup = fftSetup else { return }
        vDSP_DFT_Execute(setup, realIn, imagIn, &realOut, &imagOut)
        
        for i in magnitudes.indices {
            magnitudes[i] = sqrt(realOut[i]*realOut[i] + imagOut[i]*imagOut[i])
        }
        
        let bassEnd = min(8, magnitudes.count)
        let midStart = bassEnd
        let midEnd = min(64, magnitudes.count)
        let highStart = midEnd
        let highEnd = magnitudes.count
        
        let bassSum = magnitudes[0..<bassEnd].reduce(0, +) / Float(bassEnd)
        let midSum = magnitudes[midStart..<midEnd].reduce(0, +) / Float(midEnd - midStart)
        let highSum = magnitudes[highStart..<highEnd].reduce(0, +) / Float(highEnd - highStart)
        
        let normalizedBass = min(1.0, bassSum * 3.0)
        let normalizedMid = min(1.0, midSum * 4.0)
        let normalizedHigh = min(1.0, highSum * 6.0)
        
        let totalEnergy = (normalizedBass + normalizedMid + normalizedHigh) / 3.0
        
        energyHistory.append(normalizedBass)
        if energyHistory.count > historySize {
            energyHistory.removeFirst()
        }
        
        let averageEnergy = energyHistory.reduce(0, +) / Float(energyHistory.count)
        let variance = energyHistory.reduce(Float.zero) { sum, energy in
            let delta = energy - averageEnergy
            return sum + delta * delta
        } / Float(energyHistory.count)
        let dynamicThreshold = averageEnergy + sqrt(variance) * 1.5
        
        let beatDetected = normalizedBass > dynamicThreshold && normalizedBass > lastBassEnergy * 1.3 && normalizedBass > 0.2
        lastBassEnergy = normalizedBass
        
        let bands = bandRanges.enumerated().map { i, range -> Float in
            let avg = magnitudes[range].reduce(0, +) / Float(range.count)
            let freqGain = 5.0 + Float(i) * 0.5
            return min(1.0, avg * freqGain)
        }

        DispatchQueue.main.async {
            self.lastAudioTime = Date()
            let smoothing: Float = 0.3
            self.state.bassLevel = self.state.bassLevel * (1 - smoothing) + normalizedBass * smoothing
            self.state.midLevel = self.state.midLevel * (1 - smoothing) + normalizedMid * smoothing
            self.state.highLevel = self.state.highLevel * (1 - smoothing) + normalizedHigh * smoothing
            self.state.audioIntensity = totalEnergy
            self.state.smoothedIntensity = self.state.smoothedIntensity * 0.8 + totalEnergy * 0.2
            self.state.frequencyData = bands
            self.state.beatDetected = beatDetected
        }
    }
}
