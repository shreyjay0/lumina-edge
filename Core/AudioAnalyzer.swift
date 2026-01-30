import Foundation
import ScreenCaptureKit
import AVFoundation
import Accelerate

class AudioAnalyzer: NSObject, SCStreamOutput {
    private let state: VisualizerState
    private var stream: SCStream?
    private let fftSize = 1024
    private lazy var fftSetup = vDSP_DFT_zop_CreateSetup(nil, vDSP_Length(fftSize), .FORWARD)
    
    private var lastBassEnergy: Float = 0
    private var beatThreshold: Float = 0.15
    private var energyHistory: [Float] = []
    private let historySize = 43
    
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
        SCShareableContent.getWithCompletionHandler { [weak self] content, error in
            guard let self = self, let content = content, error == nil else {
                return
            }
            
            guard let display = content.displays.first else {
                return
            }
            
            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.capturesAudio = true
            config.excludesCurrentProcessAudio = true
            
            self.stream = SCStream(filter: filter, configuration: config, delegate: nil)
            
            do {
                try self.stream?.addStreamOutput(self, type: .audio, sampleHandlerQueue: .global(qos: .userInteractive))
                self.stream?.startCapture { error in
                }
            } catch {
            }
        }
    }
    
    func stop() {
        stream?.stopCapture { _ in }
        stream = nil
    }
    
    func stream(_ stream: SCStream, didOutputAudioSampleBuffer sampleBuffer: CMSampleBuffer) {
        guard let pcmBuffer = self.pcmBuffer(from: sampleBuffer) else { return }
        self.process(buffer: pcmBuffer)
    }
    
    private func pcmBuffer(from sampleBuffer: CMSampleBuffer) -> AVAudioPCMBuffer? {
        guard let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer) else { return nil }
        let audioFormat = AVAudioFormat(cmAudioFormatDescription: formatDescription)
        
        let frameCount = AVAudioFrameCount(CMSampleBufferGetNumSamples(sampleBuffer))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        try? sampleBuffer.copyTo(buffer: buffer)
        return buffer
    }
    
    private func process(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let count = min(Int(buffer.frameLength), fftSize)
        
        let realIn = Array(UnsafeBufferPointer(start: channelData, count: count))
        let imagIn = [Float](repeating: 0, count: count)
        var realOut = [Float](repeating: 0, count: count)
        var imagOut = [Float](repeating: 0, count: count)
        
        guard let setup = fftSetup else { return }
        vDSP_DFT_Execute(setup, realIn, imagIn, &realOut, &imagOut)
        
        var magnitudes = [Float](repeating: 0, count: count / 2)
        for i in 0..<count/2 {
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
        let variance = energyHistory.map { ($0 - averageEnergy) * ($0 - averageEnergy) }.reduce(0, +) / Float(energyHistory.count)
        let dynamicThreshold = averageEnergy + sqrt(variance) * 1.5
        
        let beatDetected = normalizedBass > dynamicThreshold && normalizedBass > lastBassEnergy * 1.3 && normalizedBass > 0.2
        lastBassEnergy = normalizedBass
        
        var bands = [Float](repeating: 0, count: 32)
        let binSize = magnitudes.count / 32
        for i in 0..<32 {
            let start = i * binSize
            let end = min(start + binSize, magnitudes.count)
            if start < end {
                let range = start..<end
                bands[i] = min(1.0, magnitudes[range].reduce(0, +) / Float(range.count) * 5.0)
            }
        }
        
        DispatchQueue.main.async {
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

extension CMSampleBuffer {
    func copyTo(buffer: AVAudioPCMBuffer) throws {
        guard let formatDescription = CMSampleBufferGetFormatDescription(self) else { return }
        let audioFormat = AVAudioFormat(cmAudioFormatDescription: formatDescription)
        
        if audioFormat.commonFormat == .pcmFormatFloat32 {
            try self.withAudioBufferList { audioBufferList, _ in
                let srcData = audioBufferList.pointee.mBuffers.mData
                let dstData = buffer.floatChannelData![0]
                memcpy(dstData, srcData, Int(buffer.frameLength) * MemoryLayout<Float>.size)
            }
        }
    }
    
    func withAudioBufferList(_ body: (UnsafePointer<AudioBufferList>, Int) throws -> Void) throws {
        var bufferList = AudioBufferList()
        var blockBuffer: CMBlockBuffer?
        let status = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            self,
            bufferListSizeNeededOut: nil,
            bufferListOut: &bufferList,
            bufferListSize: MemoryLayout<AudioBufferList>.size,
            blockBufferAllocator: nil,
            blockBufferMemoryAllocator: nil,
            flags: 0,
            blockBufferOut: &blockBuffer
        )
        if status == noErr {
            try body(&bufferList, MemoryLayout<AudioBufferList>.size)
        }
    }
}
