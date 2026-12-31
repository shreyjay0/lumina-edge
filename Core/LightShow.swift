import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Stage coordinates use a 1600 × 1000 design space. The preview exporter
/// consumes these same drawing commands, including the live beat envelopes.
struct LightShow {
    struct Mark: Encodable {
        var points: [CGPoint]
        var colors: [String]
        var alpha: Double
        var width: Double
        var height: Double = 0  // A positive height denotes a radial pool.
    }

    let music: Rhythm
    let now: Double
    let palette: String
    let automatic: Bool
    let reduced: Bool
    let flashes: Bool
    let treble: Double
    var ambient = false

    private var colors: [String] {
        switch palette {
        case "Ember": return ["6221A6","FD416D","FFB982","FF7233","D01C62","4B165B"]
        case "Ultraviolet": return ["234EFC","8455FF","F7C3FF","C737FF","FF367A","EF532A"]
        case "Glacier": return ["163CD9","249DFF","C4FAFF","62F5FF","3776FF","5826F5"]
        default: return ["114EFF","00DEFF","66FAFF","7170FF","EA48FF","FF6078"]
        }
    }

    func render(_ emit: (Mark) -> Void) {
        if !ambient && !reduced {
            renderImpact(emit)
            return
        }
        let t = reduced ? 0.7 : music.phase * 0.66
        let age = max(0, now - music.beat)
        let kick = reduced ? 0 : exp(-age * 6.2)
        let drop = reduced ? 0 : exp(-max(0, now - music.drop) * 1.65)
        let power = min(1, music.energy * 1.75)
        let drive = automatic ? min(1, power + music.bpm / 480) : 1.0
        let accent = reduced ? 0 : min(1, treble)
        let glow = (0.42 + 0.42 * power + 0.23 * kick) * drive
        let ink = colors
        func pool(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: String, _ alpha: Double) {
            emit(Mark(points: [CGPoint(x: x, y: y)], colors: [color], alpha: alpha, width: w, height: h))
        }
        pool(220, 540, 870, 650, ink[1], 0.09 + glow * 0.28)
        pool(1310, 440, 850, 630, ink[4], 0.055 + glow * 0.2)
        pool(800, 510, 810, 415, ink[3], 0.2 + power * 0.18)
        // Every four beats the emphasis travels to the opposite fold.
        let direction = reduced ? 0 : sin(Double(music.beatCount) * .pi / 4)
        let sweep = direction * kick * drive
        // Build each surface from two boundaries once. Interpolate fine
        // filaments between them so depth and folds change together.
        let wave = 145 + 68 * power + 32 * kick * drive + 80 * drop
        for k in 0..<3 {
            var spine = [CGPoint]()
            var span = [Double]()
            var curve = [Double]()
            for i in 0...160 {
                let x = Double(i) * 10
                let v = Double(i) * .pi / 80
                let q = v + t * 0.62 + Double(k) * 0.68 + 0.14 * sweep * sin(v)
                let y = 510 + wave * sin(q * 1.17 - 0.7) * sin(v * 0.58 + 0.2)
                    + 92 * sin(v * 1.85 + t * 0.38 + Double(k) * 0.43)
                spine.append(CGPoint(x: x, y: y))
                span.append((218 + 158 * drop + 40 * kick * drive) * cos(q * 1.48 + Double(k) * 0.44) + 120 * sin(q * 0.93) - 20)
                curve.append(90 * sin(v * 1.66 + t))
            }
            let weight = 1 + (Double(k) - 1) * sweep * 0.28
            let light = (k == 1 ? 1.0 : 0.69) * weight * (0.75 + glow * 0.5 + kick * 0.24 + drop * 0.35)
            let ramp = automatic && !reduced && (music.beatCount / 16) % 2 == 1 ? Array(ink.reversed()) : ink
            for j in 0...56 {
                let a = pow(Double(j) / 56, 1.45)
                let points = spine.indices.map { i in
                    CGPoint(x: spine[i].x, y: Double(spine[i].y) + a * span[i] + a * a * curve[i])
                }
                let opacity = 0.034 + 0.13 * pow(1 - a, 6) + (0.15 + accent * 0.12) * pow(1 - a, 60)
                emit(Mark(points: points, colors: ramp, alpha: opacity * light, width: j == 0 ? 2.6 : 3.2))
            }
        }
        if !reduced && flashes && now >= music.flash && now - music.flash < 0.24 {
            pool(800, 500, 1500, 1100, "D6EFFF", 0.42 * exp(-14 * (now - music.flash)))
        }
    }
}

private extension LightShow {
    static let strands: [(Double, Double)] = (0...84).map { index in
        let a = pow(Double(index) / 84, 1.45)
        return (a, 0.023 + 0.075 * pow(1 - a, 5) + 0.23 * pow(1 - a, 48))
    }

    func renderImpact(_ emit: (Mark) -> Void) {
        // Interpolate the sample clock to display refresh without inventing beats.
        let rate = music.bpm > 0 ? music.bpm / 60 : 1.5
        let phase = music.phase + min(0.05, max(0, now - music.lastSound)) * rate
        let time = phase * .pi / 4
        let age = max(0, now - music.beat)
        let elapsed = max(0, now - music.drop)
        let drop = exp(-elapsed * 1.42)
        let track = music.drift
        let live = min(1, music.energy * 1.55 + exp(-elapsed * 0.23))
        let drive = automatic ? min(1, live + rate * 0.13) : 1.0
        let pull = music.pull
        let power = (1 - 0.92 * pull) * (1 + 0.13 * live)
        let direction = sin(1.82 * track + 0.35 * sin(time))
        let hit = music.strength * (1 - exp(-128 * age)) * exp(-age * rate * 4.6)
        let sway = 0.28 * sin(time * 0.75) + live * (0.92 * sin(time * 0.48) + 0.4 * sin(track))
        let angle = drive * (sway + 0.19 * hit * direction)
        let cs = cos(angle), sn = sin(angle)

        // Slowly blend the default cyan/violet wash into copper on intense passages.
        let warmth = min(1, max(0, (live - 0.25) * (0.72 + 0.65 * sin(track * 0.7))))
        let ink = impactColors(warmth)
        func wash(_ x: Double, _ y: Double, _ radius: Double, _ color: String, _ alpha: Double) {
            emit(Mark(points: [CGPoint(x: x, y: y)], colors: [color],
                      alpha: alpha * power, width: radius, height: radius))
        }
        let offset = 440 * sin(time * 0.75)
        wash(130, 500 + offset, 1050, ink[1], 0.12 + 0.12 * live + hit * (0.24 + direction * 0.16) + 0.34 * drop)
        wash(1480, 500 - offset, 1080, ink[4], 0.13 + 0.1 * live + hit * (0.24 - direction * 0.16) + 0.3 * drop)
        wash(800, 500, 1000, ink[3], 0.13 + 0.35 * drop)

        for index in -1...1 {
            let k = Double(index)
            // The center attacks first. Outer folds trail it by 18–42 ms.
            let delay = abs(k) * (0.030 + k * 0.012 * sin(track))
            let localAge = max(0, age - delay)
            let f = min(1, localAge * rate)
            let impulse = music.strength * (1 - exp(-128 * localAge)) * exp(-f * (4.6 + k * 0.55))
            let reach = 260 + drive * (190 * live + 235 * impulse + 190 * drop)
            let expand = 1 - 0.965 * pull
            let lag = 0.68 * k + 0.21 * sin(track * 0.85 + k * 1.7)
            var spine = [Double](), fold = [Double](), curl = [Double]()
            spine.reserveCapacity(201)
            fold.reserveCapacity(201)
            curl.reserveCapacity(201)
            for j in 0...200 {
                let u = Double(j - 100) / 80
                let v = u * Double.pi
                let q = v + time + lag + 0.14 * sin(track + v * 0.8)
                let wave = sin(q * 0.99) * 0.73 + 0.27 * sin(v * 1.86 - time + k * 0.56)
                let d = (abs(u) - f * 2.25) / 0.34
                let front = exp(-d * d) * sin(f * .pi) * music.strength
                let push = direction * drive * (front * 125 * (1 + live) + impulse * 100 * cos(v * 0.62))
                spine.append(expand * (reach * wave + k * (95 + live * 105 + drop * 175) + push))
                let width = 330 + live * 155 + impulse * 165
                fold.append(expand * (width * cos(v * 1.33 + time + k * 1.14) + 130 * sin(q * 0.81)))
                curl.append(expand * 140 * sin(v * 1.7 - time + k + 0.26 * sin(track)))
            }
            let light = (index == 0 ? 1.0 : 0.77) * power * (1 + impulse * 1.5 + drop * 0.65)
            for (a, alpha) in Self.strands {
                let points = spine.indices.map { j -> CGPoint in
                    let x = Double(j * 10 - 1000)
                    let y = spine[j] + a * fold[j] + a * a * curl[j]
                    let rotatedX: Double = 800 + cs * x - sn * y
                    let rotatedY: Double = 500 + sn * x + cs * y
                    return CGPoint(x: rotatedX, y: rotatedY)
                }
                let width = a == 0 ? 2.4 + impulse * 3 + min(1, treble) : 2.9
                emit(Mark(points: points, colors: ink, alpha: min(1, alpha * light), width: width))
            }
        }
        if flashes && now >= music.flash && now - music.flash < 0.24 {
            wash(800, 500, 1500, "D6EFFF", 0.42 * exp(-14 * (now - music.flash)))
        }
    }

    func impactColors(_ blend: Double) -> [String] {
        guard palette == "Aurora" else { return colors }
        let cold = [0x163DFF, 0x00BFFF, 0x40FFEF, 0x7270FF, 0xDB39FF, 0xFF5078]
        let warm = [0x4813E1, 0xDB1565, 0xFF5833, 0xFFBD62, 0xFF345B, 0x8000CE]
        let dusk = [0x2E25EC, 0x6534FF, 0xCD82FF, 0xFE4CA9, 0xFF337A, 0xC827D7]
        let fraction = blend < 0.5 ? blend * 2 : (blend - 0.5) * 2
        let mix = fraction * fraction * (3 - 2 * fraction)
        return zip(blend < 0.5 ? cold : dusk, blend < 0.5 ? dusk : warm).map { a, b in
            var rgb = 0
            for shift in [16, 8, 0] {
                let start = Double((a >> shift) & 255)
                let end = Double((b >> shift) & 255)
                rgb = (rgb << 8) | Int((start + mix * (end - start)).rounded())
            }
            return String(format: "%06X", rgb)
        }
    }
}
