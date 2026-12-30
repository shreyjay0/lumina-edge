import Foundation
import Accelerate
import CoreAudio
import IOKit.ps

final class AudioAnalyzer {
    private let state: VisualizerState
    private var source: AudioSource?
    private let makeSource: () -> AudioSource
    private let fftSize = AudioWindow.size
    private lazy var fftSetup = vDSP_DFT_zop_CreateSetup(nil, vDSP_Length(fftSize), .FORWARD)
    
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
    private var energyHistory: [Float] = []
    private let historySize = 43
    private var idleTimer: Timer?
    private let queue = DispatchQueue(label: "lumina.audio", qos: .userInteractive)

    private var policy = PlaybackPolicy()
    private var onBattery = false
    private var nextPowerCheck = 0.0
    private var recovery: DispatchWorkItem?
    private var route = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
        mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    private lazy var routeChanged: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        self?.outputChanged()
    }

    func outputChanged() {
        guard source != nil || recovery != nil else { return }
        scheduleRecovery(attempt: 1)
    }

    private func scheduleRecovery(attempt: Int) {
        recovery?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.connect(attempt: attempt) }
        recovery = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (attempt == 1 ? 0.35 : 1.0), execute: work)
    }

    private func refreshPower() {
        let now = ProcessInfo.processInfo.systemUptime
        if now >= nextPowerCheck {
            nextPowerCheck = now + 10
            if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
               let supply = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() {
                onBattery = (supply as String) == kIOPSBatteryPowerValue
            }
        }
        let save = policy.conserve(at: now, enabled: state.batteryAware, battery: onBattery,
                                   lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
        if save != state.conserving { state.conserving = save }
    }

    init(state: VisualizerState, makeSource: @escaping () -> AudioSource = { SystemAudio() }) {
        self.makeSource = makeSource
        self.state = state
        let listener = routeChanged
        let status = AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &route, .main, listener)
        if status != noErr { NSLog("Cannot monitor audio output changes (%d)", status) }
    }
    
    deinit {
        let listener = routeChanged
        AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &route, .main, listener)
        stop()
        if let setup = fftSetup {
            vDSP_DFT_DestroySetup(setup)
        }
    }
    
    var onSessionFailure: ((String) -> Void)?
    private var lastPacket: Date?

    func beginSession(_ mode: StageMode) {
        if source == nil || (lastPacket?.timeIntervalSinceNow ?? -10) < -5 { start() }
        guard source != nil else {
            onSessionFailure?(state.captureStatus)
            return
        }
        state.playing = mode
    }

    func start() { connect(attempt: 0) }

    private func connect(attempt: Int) {
        stop()
        policy = PlaybackPolicy()
        refreshPower()
        queue.async { [weak self] in
            self?.energyHistory.removeAll(keepingCapacity: true)
            self?.lastBassEnergy = 0
        }
        let tap = makeSource()
        source = tap
        clearLevels()
        state.rhythm = Rhythm()
        state.captureStatus = "Listening for system audio…"
        lastPacket = Date()
        do {
            try tap.start(on: queue) { [weak self, weak tap] samples, rate in
                guard let tap = tap else { return }
                self?.process(samples, rate: rate, tap: tap)
            }
        } catch {
            stop()
            if attempt > 0 && attempt < 3 {
                state.captureStatus = "Reconnecting to audio output…"
                scheduleRecovery(attempt: attempt + 1)
                return
            }
            state.captureStatus = error.localizedDescription
            if state.running {
                state.playing = nil
                DispatchQueue.main.async { [weak self] in self?.onSessionFailure?(error.localizedDescription) }
            }
            return
        }
        idleTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.refreshPower()
            let state = self.state
            if let date = self.lastPacket, date.timeIntervalSinceNow < -5 {
                state.captureStatus = "No audio received · check System Audio Recording Only access"
                self.lastPacket = nil
            }
            guard state.active, state.rhythm.visibility(Date.timeIntervalSinceReferenceDate) == 0 else { return }
            self.clearLevels()
        }
    }

    private func clearLevels() {
        state.active = false
        state.bassLevel = 0
        state.midLevel = 0
        state.highLevel = 0
        state.audioIntensity = 0
        state.smoothedIntensity = 0
        state.frequencyData = Array(repeating: 0, count: 32)
        state.beatDetected = false
    }

    func stop() {
        recovery?.cancel()
        recovery = nil
        idleTimer?.invalidate()
        idleTimer = nil
        source?.stop()
        source = nil
    }

    private func process(_ realIn: [Float], rate: Double, tap: AudioSource) {
        let frames = realIn.count
        var power: Float = 0
        vDSP_measqv(realIn, 1, &power, vDSP_Length(frames))
        let rms = sqrt(Double(power))
        guard rms > 0.00005 else { return }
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
            let freqGain = (5.0 + Float(i) * 0.5) * 20 / Float(frames)
            return min(1.0, avg * freqGain)
        }

        let stamp = ProcessInfo.processInfo.systemUptime
        let bassBin = min(magnitudes.count - 1, max(1, Int(190 * Double(frames) / rate)))
        let low = Double(magnitudes[1...bassBin].max() ?? 0) / Double(frames)
        DispatchQueue.main.async {
            guard self.source === tap else { return }
            self.lastPacket = Date()
            let delay = PlaybackPolicy.delay(self.state.visualDelay)
            let deliver = {
                guard self.source === tap, self.policy.accept(stamp, rms: rms, displayedAt: ProcessInfo.processInfo.systemUptime) else { return }
                if rms >= PlaybackPolicy.quietThreshold && self.state.conserving { self.state.conserving = false }
                let now = Date.timeIntervalSinceReferenceDate
                let gain = self.state.scene.sensitivity
                self.state.rhythm.update(now, bass: low * 12,
                                         level: rms * 5, flashes: self.state.flashes,
                                         sensitivity: gain)
                if !self.state.active {
                    self.state.captureStatus = "Listening for system audio…"
                    self.state.active = true
                }
                let smoothing: Float = 0.3
                self.state.bassLevel = self.state.bassLevel * (1 - smoothing) + normalizedBass * smoothing
                self.state.midLevel = self.state.midLevel * (1 - smoothing) + normalizedMid * smoothing
                self.state.highLevel = self.state.highLevel * (1 - smoothing) + normalizedHigh * smoothing
                self.state.audioIntensity = totalEnergy
                self.state.smoothedIntensity = self.state.smoothedIntensity * 0.8 + totalEnergy * 0.2
                self.state.frequencyData = bands
                self.state.beatDetected = beatDetected
            }
            if delay == 0 { deliver() }
            else { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: deliver) }
        }
    }
}
