import Foundation

@main
struct RhythmTests {
    static func main() throws {
        precondition(PlaybackPolicy.delay(-10) == 0 && PlaybackPolicy.delay(600) == 0.5)
        precondition(PlaybackPolicy.delay(175) == 0.175)
        var timing = PlaybackPolicy()
        precondition(timing.accept(1, rms: 0.1, displayedAt: 1.5))
        precondition(!timing.accept(0.9, rms: 1, displayedAt: 1.4))
        precondition(timing.accept(2, rms: 0.001, displayedAt: 2.5))
        precondition(!timing.conserve(at: 2, enabled: true, battery: true, lowPower: false))
        precondition(timing.conserve(at: 3, enabled: true, battery: true, lowPower: false))
        precondition(timing.conserve(at: 3, enabled: true, battery: false, lowPower: true))
        precondition(!timing.conserve(at: 3, enabled: false, battery: true, lowPower: true))
        precondition(!timing.conserve(at: 3, enabled: true, battery: false, lowPower: false))
        precondition(timing.accept(4, rms: 0.2, displayedAt: 4.5))
        precondition(!timing.conserve(at: 4, enabled: true, battery: true, lowPower: false))
        precondition(!timing.conserve(at: 5.99, enabled: true, battery: true, lowPower: false))
        precondition(timing.conserve(at: 6, enabled: true, battery: true, lowPower: false))
        precondition(!timing.accept(4, rms: 0.5, displayedAt: 6))
        precondition(timing.conserve(at: 6, enabled: true, battery: true, lowPower: false))
        print("Delay limits, reordered frames, quiet timing and full-rate recovery passed")
        let window = AudioWindow()
        var packets = [[Float]]()
        let left = (0..<500).map { Float($0) }
        let right = left.map { $0 + 2 }
        window.consume(left, right, stride: 1, count: 500) { packets.append($0) }
        precondition(packets.isEmpty)
        var stereo = [Float]()
        for frame in 500..<2048 {
            stereo.append(Float(frame))
            stereo.append(Float(frame + 2))
        }
        stereo.withUnsafeBufferPointer { buf in
            let ptr = buf.baseAddress!
            window.consume(ptr, ptr + 1, stride: 2, count: 1548) { packets.append($0) }
        }
        let expected: [Float] = (1...2048).map { Float($0) }
        precondition(packets.count == 2)
        precondition(packets.joined().elementsEqual(expected))
        // Sustained bass and kicks can both exceed the visual ceiling.
        for gain in [0.35, 1.0, 1.8] {
            var heavy = Rhythm()
            for frame in 0...300 {
                let t = Double(frame) / 100
                let bed = 1.2 + 0.09 * sin(43 * t)
                let attack = frame >= 100 && (frame - 100) % 40 < 4
                heavy.update(t, bass: gain * (attack ? 3.1 : bed), level: 0.9, flashes: false)
                if frame == 99 { precondition(heavy.beatCount == 1) }
            }
            precondition(heavy.beatCount == 7 && abs(heavy.bpm - 150) < 0.01)
            precondition(heavy.drop < 0 && heavy.strength <= 1)
        }
        print("Sustained bass, kick separation and gain variation passed")
        // Both levels clip visually at high sensitivity. Compare the original
        // signal so that only a real loudness jump triggers a drop.
        for gain in [0.25, 1.0, 2.4, 3.0] {
            var breakdown = Rhythm()
            for frame in 0..<200 {
                breakdown.update(Double(frame) / 100, bass: 0.12, level: 0.75,
                                 flashes: false, sensitivity: gain)
            }
            var unchanged = breakdown
            unchanged.update(2, bass: 1.1, level: 0.75, flashes: false, sensitivity: 3)
            precondition(unchanged.beat == 2 && unchanged.drop < 0)
            breakdown.update(2, bass: 1.1, level: 2.5, flashes: false, sensitivity: gain)
            precondition(breakdown.drop == 2 && breakdown.energy <= 1)
        }
        print("Unclipped drop contrast and gain-only changes passed")
        var live = ScenePreset()
        live.adjustSensitivity(by: 1)
        precondition(live.sensitivity == 1.05)
        live.adjustSensitivity(by: -100)
        precondition(live.sensitivity == 0.25)
        live.adjustSensitivity(by: 100)
        precondition(live.sensitivity == 3)
        var steady = Rhythm()
        for i in 0...200 {
            let gain = i < 100 ? 0.25 : 3.0
            steady.update(Double(i) / 100, bass: 0.5, level: 0.2, flashes: true, sensitivity: gain)
        }
        precondition(steady.beatCount == 0 && steady.flash < 0)
        steady.update(2.01, bass: 1.2, level: 0.6, flashes: true, sensitivity: 3)
        precondition(steady.beatCount == 1)
        print("Live gain bounds, false-trigger protection and next kick passed")
        var r = Rhythm()
        for i in 0...300 {
            let kick = i % 50 == 0
            r.update(Double(i) / 100, bass: kick ? 0.85 : 0.02,
                     level: kick ? 0.65 : 0.15, flashes: false)
        }
        precondition(abs(r.bpm - 120) < 0.01)
        precondition(r.drop < 0 && r.flash < 0)
        for i in 301..<450 {
            r.update(Double(i) / 100, bass: 0.04, level: 0.2, flashes: true)
        }
        precondition(r.pull > 0.8)
        r.update(4.5, bass: 0.9, level: 0.85, flashes: true)
        precondition(r.drop == 4.5 && r.flash == 4.5)
        func frame(_ time: Double, reduced: Bool = false) -> [LightShow.Mark] {
            var marks = [LightShow.Mark]()
            LightShow(music: r, now: time, palette: "Aurora", automatic: false,
                      reduced: reduced, flashes: true, treble: 0.4).render { marks.append($0) }
            return marks
        }
        precondition(r.pull == 0)
        var ambient = [LightShow.Mark]()
        LightShow(music: r, now: 4.55, palette: "Aurora", automatic: false,
                  reduced: false, flashes: false, treble: 0.4, ambient: true).render { ambient.append($0) }
        let drop = frame(4.5)
        precondition(ambient[3].points.count == 161 && drop[3].points.count == 201)
        let kick = frame(4.55)
        let ys = kick.filter { $0.height == 0 }.flatMap { $0.points.map { $0.y } }
        precondition(ys.min()! < 0 && ys.max()! > 1000)
        var soft = Rhythm()
        soft.update(0, bass: 0.23, level: 0.15, flashes: false)
        precondition(soft.strength < r.strength)
        let lastBeat = soft.beat
        soft.update(0.6, bass: 0.01, level: 0.12, flashes: false)
        precondition(soft.beat == lastBeat)
        print("Live attack strength, breakdown, full-height drop and Ambient separation passed")
        let rest = frame(5.4)
        let calm = frame(4.5, reduced: true)
        precondition(drop.count == rest.count + 1)
        precondition(drop.allSatisfy { $0.width > 0 && ($0.height == 0 || $0.height >= 400) })
        precondition(calm.allSatisfy { $0.width > 0 && $0.width < 1500 })
        precondition(drop[3].points != rest[3].points && drop[3].alpha > rest[3].alpha)
        precondition(drop.allSatisfy { $0.points.allSatisfy { $0.x.isFinite && $0.y.isFinite } })
        print("Stereo windowing, light cues and reduced motion passed")
        r.burst(4.6, flashes: true)
        precondition(r.flash == 4.5)
        precondition(r.visibility(5) == 1 && r.visibility(6.5) == 0.5 && r.visibility(8) == 0)
        r.update(9, bass: 0.1, level: 0.1, flashes: false)
        precondition(r.bpm == 0 && r.drop < 0 && r.flash < 0)
        var scene = ScenePreset()
        scene.mode = .auto
        scene.palette = "Glacier"
        scene.sensitivity = 2.2
        let data = try JSONEncoder().encode([scene])
        let saved = try JSONDecoder().decode([ScenePreset].self, from: data)[0]
        precondition(saved.id == scene.id && saved.mode == .auto && saved.hue == 0.57 && saved.sensitivity == 2.2)
        print("Scene persistence, tempo, drop, flash cooldown, idle fade and restart passed")
    }
}
