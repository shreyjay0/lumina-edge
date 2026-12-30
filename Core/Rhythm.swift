import Foundation

struct Rhythm {
    private(set) var bpm = 0.0
    private(set) var beat = -100.0
    private(set) var beatCount = 0
    private(set) var drop = -100.0
    private(set) var flash = -100.0
    private(set) var energy = 0.0
    private(set) var phase = 0.0
    private(set) var lastSound = -100.0
    private(set) var strength = 0.0
    private(set) var drift = 0.0
    private(set) var pull = 0.0
    private var previous = -100.0
    private var bassFloor = 0.0
    private var lastGain = 1.0
    private var previousBass = 0.0
    private var recentPeak = 0.0
    private var dropBaseline = 0.0
    private var buildup = 0.0
    private var intervals = [Double]()

    mutating func burst(_ now: Double, flashes: Bool) {
        drop = now
        pull = 0
        if flashes && now - flash >= 1 { flash = now }
    }

    mutating func update(_ now: Double, bass inputBass: Double, level inputLevel: Double, flashes: Bool, sensitivity: Double = 1) {
        if now - lastSound > 3 { self = Rhythm() }
        // A gain adjustment must not look like a sudden bass attack.
        let gain = max(0.01, sensitivity)
        if gain != lastGain {
            let ratio = gain / lastGain
            previousBass *= ratio
            bassFloor *= ratio
            recentPeak *= ratio
            lastGain = gain
        }
        let rawBass = inputBass * gain
        let dt = min(0.1, max(0, now - previous))
        previous = now
        lastSound = now
        phase += dt * (bpm > 0 ? bpm / 60 : 1.5)
        // Track musical contrast before gain or clipping. A slider move
        // must neither create nor erase a drop in the underlying mix.
        dropBaseline += (inputLevel - dropBaseline) * dt * 1.5
        let level = min(1, inputLevel * gain)
        energy += (level - energy) * dt * 1.5
        // Let the mix steer a continuous phase independently of discrete kicks.
        // Keep visual motion bounded, but retain headroom for kick transients.
        let bass = min(1, rawBass)
        drift += dt * (0.24 + 0.7 * energy + 0.28 * bass)
        defer {
            previousBass = rawBass
            bassFloor += (rawBass - bassFloor) * dt * 4
            recentPeak = max(rawBass, recentPeak * exp(-1.4 * dt))
        }
        // Arm a drop after sustained music with little low end.
        if inputLevel > 0.05 && inputBass < 0.28 {
            buildup = min(2, buildup + dt)
        } else if inputBass < 0.55 {
            buildup = max(0, buildup - dt)
        }
        let target = beatCount >= 2 && now - beat > 0.65 && now - beat < 2.6
            ? min(1, max(0, (buildup - 0.45) / 0.65)) : 0
        pull += (target - pull) * (1 - exp(-dt * (target > pull ? 6 : 3)))
        let gap = now - beat
        if gap > 2 {
            bpm = 0
            intervals.removeAll()
        }
        // Require an attack above both the sustained bed and the decaying
        // peak. This rejects lingering tails and fluctuations in a held note.
        let rise = rawBass - previousBass
        guard gap >= 0.23, rawBass > max(0.18, bassFloor * 1.32, recentPeak * 0.53),
              rise > max(0.05, bassFloor * 0.18) else { return }
        if gap <= 1 {
            intervals.append(gap)
            if intervals.count > 7 { intervals.removeFirst() }
            bpm = 60 / intervals.sorted()[intervals.count / 2]
        }
        let contrast = (rawBass - bassFloor) / max(1, rawBass, recentPeak)
        strength = min(1, max(0.22, contrast * 1.15 + level * 0.22))
        pull = 0
        beat = now
        beatCount += 1
        if buildup >= 0.8 && inputBass > 0.55 && inputLevel > dropBaseline * 1.25 && now - drop > 4 {
            burst(now, flashes: flashes)
        }
        if inputBass > 0.45 { buildup = 0 }
        if flashes && now - flash >= 1 { flash = now }
    }

    func visibility(_ now: Double) -> Double {
        min(1, max(0, (3 - (now - lastSound)) / 2))
    }
}
