import SwiftUI

struct VisualizerView: View {
    @ObservedObject var state: VisualizerState
    
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                renderPattern(context: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .edgesIgnoringSafeArea(.all)
    }
    
    private func renderPattern(context: GraphicsContext, size: CGSize, time: Double) {
        guard state.isEnabled && !state.isAnimationStopped else { return }
        
        let rect = CGRect(origin: .zero, size: size)
        let colors = [state.color1, state.color2, state.color3]
        let thickness = state.thickness
        let baseBass = max(0.3, CGFloat(state.bassLevel)) * state.bassReactivity
        let baseMid = max(0.3, CGFloat(state.midLevel)) * state.midReactivity
        let baseHigh = max(0.3, CGFloat(state.highLevel)) * state.highReactivity
        let baseIntensity = max(0.3, CGFloat(state.smoothedIntensity))
        let high = state.audioReactiveMode == .disabled ? 0.5 : baseHigh
        let bass = state.audioReactiveMode == .disabled ? 0.5 : baseBass
        let mid = state.audioReactiveMode == .disabled ? 0.5 : baseMid
        let intensity = state.audioReactiveMode == .disabled ? 0.5 : baseIntensity
        
        if state.isGlowEnabled {
            context.drawLayer { subContext in
                let glowPath = createRectPath(currentRect: rect, currentRadius: state.cornerRadius)
                let glowGradient = GraphicsContext.Shading.linearGradient(
                    Gradient(colors: colors),
                    startPoint: .zero,
                    endPoint: CGPoint(x: rect.width, y: rect.height)
                )
                
                let glowIntensity = intensity * (1.0 + bass * 0.5)
                subContext.opacity = Double(glowIntensity) * 0.6
                subContext.addFilter(.blur(radius: state.glowWidth * 0.5))
                subContext.stroke(glowPath, with: glowGradient, style: .init(lineWidth: state.glowWidth, lineCap: .round, lineJoin: .round))
            }
        }

        let speed = state.animationSpeed
        let beat = state.beatDetected
        
        switch state.pattern {
        case .nebulaExpansion:
            renderNebulaExpansion(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .solarFlare:
            renderSolarFlare(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .neonTracer:
            renderNeonTracer(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .echoWaves, .lateralPulse:
            renderWaves(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat, side: state.pattern == .lateralPulse)
        case .streamLine, .sideDrift:
            renderDrift(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat, side: state.pattern == .sideDrift)
        case .spectrumTicks:
            renderSpectrumTicks(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .oceanSurge:
            renderOceanSurge(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .liquidOrbs:
            renderLiquidOrbs(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .frostFall:
            renderFrostFall(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .etherealMorph:
            renderEtherealMorph(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .digitalMatrix:
            renderDigitalMatrix(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .particleNexus:
            renderParticleNexus(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .cosmicVortex:
            renderCosmicVortex(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .fractalBloom:
            renderFractalBloom(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .verticalFountain:
            renderVerticalFountain(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .sideFountain:
            renderSideFountain(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .fluidCascade:
            renderFluidCascade(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .rhythmicTides:
            renderRhythmicTides(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        case .vertexBloom:
            renderVertexBloom(context: context, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, intensity: intensity, colors: colors, time: time, speed: speed, beat: beat)
        }
    }
    
    private func directionMultiplier() -> CGFloat {
        switch state.direction {
        case .clockwise: return 1.0
        case .counterClockwise: return -1.0
        case .centerOut: return 1.0
        case .edgesIn: return -1.0
        }
    }
    
    private func renderNebulaExpansion(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let path = edgePath(rect: rect, thickness: thickness * (1.0 + bass * 2.0))
            let gradient = GraphicsContext.Shading.linearGradient(Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: rect.width, y: rect.height))
            subContext.clip(to: path, style: .init(eoFill: true))
            
            let corners = [CGPoint.zero, CGPoint(x: rect.width, y: 0), CGPoint(x: rect.width, y: rect.height), CGPoint(x: 0, y: rect.height)]
            for (i, corner) in corners.enumerated() {
                let baseOffset = (CGFloat(i) * 0.25 + CGFloat(time * Double(speed) * 0.3 * Double(directionMultiplier()))).truncatingRemainder(dividingBy: 1.0)
                let audioOffset = bass * 0.3 + (beat ? 0.2 : 0.0)
                let offset = (baseOffset + audioOffset).truncatingRemainder(dividingBy: 1.0)
                let baseRadius = rect.width * 0.3 * state.spread
                let radius = baseRadius * offset * (1.0 + bass * 1.5 + mid * 0.5)
                subContext.fill(Path(ellipseIn: CGRect(x: corner.x - radius, y: corner.y - radius, width: radius * 2, height: radius * 2)), with: gradient)
            }
            
            if beat {
                let burstRadius = rect.width * 0.4 * bass
                for corner in corners {
                    subContext.fill(Path(ellipseIn: CGRect(x: corner.x - burstRadius, y: corner.y - burstRadius, width: burstRadius * 2, height: burstRadius * 2)), with: .color(colors[0].opacity(0.6)))
                }
            }
        }
    }
    
    private func renderSolarFlare(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            subContext.clip(to: edgePath(rect: rect, thickness: thickness * (1.0 + bass)), style: .init(eoFill: true))
            
            let flareCount = beat ? 20 : 12
            for i in 0..<flareCount {
                let seed = Double(i) * 1.618
                let audioPhase = Double(bass) * 2.0 + Double(mid)
                let x = rect.width * (0.5 + 0.5 * CGFloat(sin(time * Double(speed) * 0.4 + seed + audioPhase)))
                let y = rect.height * (0.5 + 0.5 * CGFloat(cos(time * Double(speed) * 0.5 + seed * 1.3 + audioPhase)))
                
                let baseSize: CGFloat = 80
                let audioSize = baseSize * (1.0 + bass * 2.0 + mid * 0.8)
                let flareSize = audioSize * state.spread * (beat ? 1.5 : 1.0)
                let flareRect = CGRect(x: x - flareSize/2, y: y - flareSize/2, width: flareSize, height: flareSize)
                subContext.fill(Path(ellipseIn: flareRect), with: .radialGradient(Gradient(colors: [colors[i % colors.count], colors[(i + 1) % colors.count].opacity(0)]), center: CGPoint(x: flareRect.midX, y: flareRect.midY), startRadius: 0, endRadius: flareSize/2))
            }
        }
    }
    
    private func renderNeonTracer(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let perimeter = perimeterLength(rect: rect)
            let baseSpeed = 300 * Double(speed) * Double(directionMultiplier())
            let audioSpeed = baseSpeed * (1.0 + Double(bass) * 2.0 + Double(mid))
            let offset = CGFloat(time * audioSpeed).truncatingRemainder(dividingBy: perimeter)
            subContext.clip(to: edgePath(rect: rect, thickness: thickness), style: .init(eoFill: true))
            
            let tracerCount = beat ? 8 : 4
            for i in 0..<tracerCount {
                let start = (offset + CGFloat(i) * (perimeter / CGFloat(tracerCount))).truncatingRemainder(dividingBy: perimeter)
                let baseLength: CGFloat = 150
                let length = baseLength * state.segmentLength * (1.0 + bass * 1.5 + high * 0.5)
                let tracerPath = Path { p in
                    p.addLines(self.pointsAlongRect(rect: rect, startOffset: start, length: length))
                }
                let lineWidth = thickness * (2.0 + bass * 3.0)
                subContext.stroke(tracerPath, with: .color(colors[i % colors.count].opacity(0.8 + Double(high) * 0.2)), style: .init(lineWidth: lineWidth, lineCap: .round))
            }
            
            if beat {
                for i in 0..<4 {
                    let burstStart = CGFloat.random(in: 0..<perimeter)
                    let burstPath = Path { p in
                        p.addLines(self.pointsAlongRect(rect: rect, startOffset: burstStart, length: 60))
                    }
                    subContext.stroke(burstPath, with: .color(colors[i % colors.count]), style: .init(lineWidth: thickness * 4, lineCap: .round))
                }
            }
        }
    }
    
    private func renderWaves(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool, side: Bool) {
        context.drawLayer { subContext in
            let baseCount = side ? 6 : 10
            let count = baseCount + (beat ? 4 : 0)
            
            for i in 0..<count {
                let baseOffset = (CGFloat(time * Double(speed) * 0.6) + CGFloat(i) / CGFloat(count)).truncatingRemainder(dividingBy: 1.0)
                let audioOffset = bass * 0.15
                let waveOffset = min(1.0, baseOffset + audioOffset)
                
                let baseInset = rect.width * 0.4
                let audioInset = baseInset * (1.0 - waveOffset) * (1.0 + bass * 0.5)
                let waveRect = rect.insetBy(dx: audioInset * (side ? 0.5 : 1.0), dy: audioInset * (side ? 1.0 : 0.5))
                
                let opacity = Double(1.0 - waveOffset) * (0.5 + Double(mid) * 0.5)
                let wavePath = createRectPath(currentRect: waveRect, currentRadius: state.cornerRadius * (1.0 - waveOffset * 0.5))
                let lineWidth = thickness * (1.0 + bass * 2.0)
                subContext.stroke(wavePath, with: .color(colors[i % colors.count].opacity(opacity)), lineWidth: lineWidth)
            }
        }
    }
    
    private func renderDrift(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool, side: Bool) {
        context.drawLayer { subContext in
            subContext.clip(to: edgePath(rect: rect, thickness: thickness * (1.0 + bass)), style: .init(eoFill: true))
            
            let baseCount = 12
            let count = baseCount + Int(mid * 8)
            
            for i in 0..<count {
                let baseSpeed = 150 * Double(speed) * Double(directionMultiplier())
                let audioSpeed = baseSpeed * (1.0 + Double(bass) * 2.0)
                let spacing = (side ? rect.height : rect.width) / CGFloat(baseCount)
                let pos = (CGFloat(time * audioSpeed) + CGFloat(i) * spacing).truncatingRemainder(dividingBy: side ? rect.height : rect.width)
                
                let segmentSize = 4 + bass * 8 + (beat ? 6 : 0)
                let driftRect = side ? CGRect(x: 0, y: pos, width: rect.width, height: segmentSize) : CGRect(x: pos, y: 0, width: segmentSize, height: rect.height)
                let opacity = 0.6 + Double(high) * 0.4
                subContext.fill(Path(driftRect), with: .color(colors[i % colors.count].opacity(opacity)))
            }
        }
    }
    
    private func renderSpectrumTicks(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let clipThickness = 120 * max(0.5, state.spread)
            subContext.clip(to: edgePath(rect: rect, thickness: clipThickness), style: .init(eoFill: true))
            
            var fullPath = Path()
            let tickCount = 32
            
            let w = rect.width
            let h = rect.height
            let nw = state.notchWidth
            let nh = state.notchHeight
            let s5 = w + 2 * nh
            
            let segments: [(start: CGFloat, length: CGFloat)] = [
                (0, s5),
                (s5, h),
                (s5 + h, w),
                (s5 + h + w, h)
            ]
            
            for segment in segments {
                for i in 0..<tickCount {
                    let idleVal = 0.05 + 0.05 * sin(time * 1.5 + Double(i) * 0.3)
                    let audioVal = CGFloat(state.frequencyData[i])
                    let val = max(audioVal, CGFloat(idleVal)) * 80 * (1.0 + bass * 0.5)
                    
                    let beatBoost: CGFloat = beat ? 1.5 : 1.0
                    let height = val * beatBoost * state.spread
                    
                    let dist = segment.start + (CGFloat(i) / CGFloat(tickCount)) * segment.length
                    let (basePoint, normal) = edgePointAndNormal(at: dist, rect: rect)
                    
                    fullPath.move(to: basePoint)
                    fullPath.addLine(to: CGPoint(x: basePoint.x + normal.x * height,
                                               y: basePoint.y + normal.y * height))
                }
            }
            
            let gradient = GraphicsContext.Shading.linearGradient(Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: rect.width, y: rect.height))
            let lineWidth: CGFloat = 2.0 + bass * 3.0
            subContext.stroke(fullPath, with: gradient, lineWidth: lineWidth)
        }
    }
    
    private func renderOceanSurge(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            subContext.clip(to: edgePath(rect: rect, thickness: thickness * (1.0 + bass)), style: .init(eoFill: true))
            
            let topLength = state.useNotch ? (rect.width + 2 * state.notchHeight) : rect.width
            
            for layer in 0..<3 {
                var path = Path()
                let layerOffset = Double(layer) * 0.3
                let amplitude = 15 * Double(bass) * Double(state.spread) + 5
                let frequency = 0.03 + Double(mid) * 0.02
                let waveSpeed = time * Double(speed) * 3.0 * Double(directionMultiplier()) + layerOffset
                
                let firstPt = edgePointAndNormal(at: 0, rect: rect).0
                path.move(to: firstPt)
                
                for d in stride(from: 0, through: topLength, by: 4) {
                    let (basePoint, normal) = edgePointAndNormal(at: d, rect: rect)
                    let waveOffset = sin(Double(d) * frequency + waveSpeed) * amplitude * (beat ? 1.5 : 1.0)
                    let p = CGPoint(x: basePoint.x + normal.x * (thickness/2 + CGFloat(waveOffset)),
                                    y: basePoint.y + normal.y * (thickness/2 + CGFloat(waveOffset)))
                    path.addLine(to: p)
                }
                
                let opacity = 0.9 - Double(layer) * 0.2
                let lineWidth = 3.0 + bass * 3.0 - CGFloat(layer)
                subContext.stroke(path, with: .color(colors[layer % colors.count].opacity(opacity)), lineWidth: lineWidth)
            }
        }
    }
    
    private func renderLiquidOrbs(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let baseCount = 15
            let count = baseCount + (beat ? 8 : 0)
            
            for i in 0..<count {
                let seed = Double(i) * 1.618
                let audioPhase = Double(bass) * 3.0
                
                let x = rect.width * (0.5 + 0.48 * CGFloat(sin(time * Double(speed) * 0.4 + seed + audioPhase)))
                let baseY = (time * Double(speed) * 0.1 + seed * 0.08).truncatingRemainder(dividingBy: 1.0)
                let y = rect.height * CGFloat(baseY)
                
                let baseSize: CGFloat = 20
                let audioSize = baseSize * (1.0 + bass * 1.5 + mid * 0.5)
                let orbSize = audioSize * state.spread * (beat && i < 5 ? 1.8 : 1.0)
                
                let opacity = 0.5 + Double(high) * 0.3 + (beat ? 0.2 : 0.0)
                subContext.fill(Path(ellipseIn: CGRect(x: x - orbSize/2, y: y - orbSize/2, width: orbSize, height: orbSize)), with: .color(colors[i % colors.count].opacity(opacity)))
            }
        }
    }
    
    private func renderFrostFall(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let particleCount = 100
            
            let audioSpeedMod = 1.0 + Double(intensity) * 1.5
            let audioSizeMod = 1.0 + CGFloat(bass) * 1.2
            
            for i in 0..<particleCount {
                let h1 = Double((i * 127) % 1000) / 1000.0
                let h2 = Double((i * 311) % 1000) / 1000.0
                let h3 = Double((i * 499) % 1000) / 1000.0
                
                let initialX = CGFloat(h1 * Double(rect.width))
                let driftSpeed = 0.3 + h2 * 0.7
                let xDrift = CGFloat(sin(time * driftSpeed + h3 * 6.28)) * 40.0 * (1.0 + mid)
                let x = (initialX + xDrift).truncatingRemainder(dividingBy: rect.width)
                let finalX = x < 0 ? x + rect.width : x
                
                let fallSpeed = 20.0 + h2 * 60.0 + h3 * 20.0
                let yOffset = h3 * Double(rect.height)
                let y = CGFloat(((time * Double(speed) * audioSpeedMod * fallSpeed) + yOffset).truncatingRemainder(dividingBy: Double(rect.height)))
                
                let isFlake = ((i * 13) % 7) < 2
                let baseSize = isFlake ? 10.0 : 3.0
                let size = baseSize * audioSizeMod * CGFloat(0.7 + h2 * 0.6)
                
                let opacity = 0.3 + h3 * 0.5 + Double(high) * 0.3
                let colorHash = Int(h1 * 811.0)
                let color = colors[colorHash % colors.count].opacity(opacity)
                
                if isFlake {
                    let rotation = Angle.degrees(time * 40.0 * (i % 2 == 0 ? 1.0 : -1.0) + h1 * 360.0)
                    let path = snowflakePath(center: CGPoint(x: finalX, y: y), size: size, rotation: CGFloat(rotation.radians))
                    subContext.stroke(path, with: .color(color), lineWidth: 1.2)
                } else {
                    subContext.fill(Path(ellipseIn: CGRect(x: finalX - size/2, y: y - size/2, width: size, height: size)), with: .color(color))
                }
            }
        }
    }
    
    private func renderEtherealMorph(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let clipThickness = thickness * (1.0 + bass * 2.0)
            subContext.clip(to: edgePath(rect: rect, thickness: clipThickness), style: .init(eoFill: true))
            
            let blobCount = beat ? 6 : 4
            for i in 0..<blobCount {
                let seed = Double(i) * 0.7
                let audioMod = Double(bass) * 2.0 + Double(mid)
                let timeSpeed = time * Double(speed)
                
                let xPhase = timeSpeed * (0.3 + seed * 0.1) + audioMod
                let yPhase = timeSpeed * (0.25 + seed * 0.15) + audioMod * 0.8
                let shiftX = rect.width * (0.5 + 0.5 * CGFloat(sin(xPhase)))
                let shiftY = rect.height * (0.5 + 0.5 * CGFloat(cos(yPhase)))
                
                let baseRadius = rect.width * 0.25 * state.spread
                let beatMult: CGFloat = beat ? 1.4 : 1.0
                let radius = baseRadius * (1.0 + bass * 1.2 + mid * 0.4) * beatMult
                
                let opacity = 0.5 + Double(high) * 0.3
                let colorIdx = i % colors.count
                let blobColor = colors[colorIdx].opacity(opacity)
                let gradientColors = [blobColor, Color.clear]
                let centerPt = CGPoint(x: shiftX, y: shiftY)
                let blobRect = CGRect(x: shiftX - radius, y: shiftY - radius, width: radius * 2, height: radius * 2)
                let gradient = Gradient(colors: gradientColors)
                subContext.fill(Path(ellipseIn: blobRect), with: .radialGradient(gradient, center: centerPt, startRadius: 0, endRadius: radius))
            }
        }
    }
    
    private func renderDigitalMatrix(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            subContext.clip(to: edgePath(rect: rect, thickness: thickness), style: .init(eoFill: true))
            let perimeter = perimeterLength(rect: rect)
            
            let baseCount = 15
            let count = baseCount + (beat ? 8 : 0)
            
            for i in 0..<count {
                let seed = Double(i) * 1.618
                let baseSpeed = 150 + 250 * CGFloat(sin(seed)) * (1.0 + bass * 2.0)
                let audioSpeed = Double(baseSpeed) * Double(speed) * Double(directionMultiplier())
                
                let baseLength: CGFloat = 40
                let length = baseLength + 100 * CGFloat(cos(seed + time)) * (1.0 + mid) * state.segmentLength
                let pos = CGFloat(time * audioSpeed).truncatingRemainder(dividingBy: perimeter)
                
                let points = pointsAlongRect(rect: rect, startOffset: pos, length: length)
                if points.count > 1 {
                    var path = Path()
                    path.addLines(points)
                    let opacity = 0.7 + Double(high) * 0.3
                    let lineWidth = thickness * (1.0 + bass * 2.0)
                    subContext.stroke(path, with: .color(colors[i % colors.count].opacity(opacity)), style: .init(lineWidth: lineWidth, lineCap: .square))
                }
            }
        }
    }
    
    private func renderParticleNexus(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let nodeCount = beat ? 15 : 10
            var nodes: [CGPoint] = []
            let perimeter = perimeterLength(rect: rect)
            
            for i in 0..<nodeCount {
                let seed = Double(i) * 2.5
                let audioOffset = Double(bass) * 80.0
                let offset = (CGFloat(time * Double(speed) * 60) + CGFloat(i) * (perimeter / CGFloat(nodeCount)) + CGFloat(sin(time + seed) * 50) + CGFloat(audioOffset)).truncatingRemainder(dividingBy: perimeter)
                if let node = pointsAlongRect(rect: rect, startOffset: offset, length: 1).first {
                    nodes.append(node)
                }
            }
            
            for (i, node) in nodes.enumerated() {
                let baseSize: CGFloat = 5
                let size = baseSize * (1.0 + bass * 2.0 + mid * 0.5) * state.spread * (beat ? 1.5 : 1.0)
                let opacity = 0.8 + Double(high) * 0.2
                subContext.fill(Path(ellipseIn: CGRect(x: node.x - size/2, y: node.y - size/2, width: size, height: size)), with: .color(colors[i % colors.count].opacity(opacity)))
                
                let nextIdx = (i + 1) % nodes.count
                let nextNode = nodes[nextIdx]
                var linePath = Path()
                linePath.move(to: node)
                linePath.addLine(to: nextNode)
                let lineOpacity = 0.3 + Double(mid) * 0.4
                let lineWidth = 1.0 + bass * 1.5
                subContext.stroke(linePath, with: .color(colors[i % colors.count].opacity(lineOpacity)), lineWidth: lineWidth)
            }
        }
    }
    
    private func renderCosmicVortex(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            subContext.clip(to: edgePath(rect: rect, thickness:  thickness * (1.0 + bass * 2.0)), style: .init(eoFill: true))
            
            let rotationSpeed = time * Double(speed) * 0.8 * Double(directionMultiplier()) + Double(bass) * 2.0
            let centerX = rect.midX + 60 * CGFloat(sin(rotationSpeed))
            let centerY = rect.midY + 60 * CGFloat(cos(rotationSpeed * 0.8))
            
            let baseRadius = max(rect.width, rect.height) * 0.5 * state.spread
            let radius = baseRadius * (1.0 + bass * 0.4 + mid * 0.2) * (beat ? 1.3 : 1.0)
            
            var vortexColors = colors
            if beat {
                vortexColors = colors.map { $0.opacity(0.9) } + [colors[0]]
            } else {
                vortexColors = colors + [colors[0].opacity(0.5)]
            }
            
            subContext.fill(Path(rect), with: .radialGradient(Gradient(colors: vortexColors),
                                                               center: CGPoint(x: centerX, y: centerY),
                                                               startRadius: 0, endRadius: radius))
        }
    }
    
    struct Geometry {
        let total: CGFloat
        let c1: CGFloat
        let c2: CGFloat
        let c3: CGFloat
        let c4: CGFloat
        let cornerMidpoints: [CGFloat]
        let segments: [(CGFloat, (CGFloat) -> (CGPoint, CGPoint))]
    }
    
    private func getGeometry(rect: CGRect) -> Geometry {
        let w = rect.width
        let h = rect.height
        let radius = state.cornerRadius
        let tl = state.useRoundedTop ? radius : 0
        let tr = state.useRoundedTop ? radius : 0
        let bl = state.useRoundedBottom ? radius : 0
        let br = state.useRoundedBottom ? radius : 0
        let nw = state.notchWidth
        let nh = state.notchHeight
        let nr: CGFloat = 8.0
        
        let qLen = nr * 1.35
        let arcLen = (.pi * radius / 2.0)
        
        var segments: [(CGFloat, (CGFloat) -> (CGPoint, CGPoint))] = []
        
        let sTopL = (w - nw) / 2.0 - tl - nr
        segments.append((sTopL, { t in (CGPoint(x: rect.minX + tl + t, y: rect.minY), CGPoint(x: 0, y: 1)) }))
        
        if state.useNotch {
            segments.append((qLen, { t in
                let p = t / qLen
                let pInv = 1.0 - p
                let p0 = CGPoint(x: rect.midX - nw/2 - nr, y: rect.minY)
                let pc = CGPoint(x: rect.midX - nw/2, y: rect.minY)
                let p1 = CGPoint(x: rect.midX - nw/2, y: rect.minY + nr)
                let x = pInv * pInv * p0.x + 2 * pInv * p * pc.x + p * p * p1.x
                let y = pInv * pInv * p0.y + 2 * pInv * p * pc.y + p * p * p1.y
                let tx = 2 * pInv * (pc.x - p0.x) + 2 * p * (p1.x - pc.x)
                let ty = 2 * pInv * (pc.y - p0.y) + 2 * p * (p1.y - pc.y)
                let m = sqrt(tx * tx + ty * ty)
                return (CGPoint(x: x, y: y), CGPoint(x: -ty / m, y: tx / m))
            }))
            segments.append((nh - nr * 2, { t in (CGPoint(x: rect.midX - nw/2, y: rect.minY + nr + t), CGPoint(x: 1, y: 0)) }))
            segments.append((qLen, { t in
                let p = t / qLen
                let pInv = 1.0 - p
                let p0 = CGPoint(x: rect.midX - nw/2, y: rect.minY + nh - nr)
                let pc = CGPoint(x: rect.midX - nw/2, y: rect.minY + nh)
                let p1 = CGPoint(x: rect.midX - nw/2 + nr, y: rect.minY + nh)
                let x = pInv * pInv * p0.x + 2 * pInv * p * pc.x + p * p * p1.x
                let y = pInv * pInv * p0.y + 2 * pInv * p * pc.y + p * p * p1.y
                let tx = 2 * pInv * (pc.x - p0.x) + 2 * p * (p1.x - pc.x)
                let ty = 2 * pInv * (pc.y - p0.y) + 2 * p * (p1.y - pc.y)
                let m = sqrt(tx * tx + ty * ty)
                return (CGPoint(x: x, y: y), CGPoint(x: -ty / m, y: tx / m))
            }))
            segments.append((nw - nr * 2, { t in (CGPoint(x: rect.midX - nw/2 + nr + t, y: rect.minY + nh), CGPoint(x: 0, y: -1)) }))
            segments.append((qLen, { t in
                let p = t / qLen
                let pInv = 1.0 - p
                let p0 = CGPoint(x: rect.midX + nw/2 - nr, y: rect.minY + nh)
                let pc = CGPoint(x: rect.midX + nw/2, y: rect.minY + nh)
                let p1 = CGPoint(x: rect.midX + nw/2, y: rect.minY + nh - nr)
                let x = pInv * pInv * p0.x + 2 * pInv * p * pc.x + p * p * p1.x
                let y = pInv * pInv * p0.y + 2 * pInv * p * pc.y + p * p * p1.y
                let tx = 2 * pInv * (pc.x - p0.x) + 2 * p * (p1.x - pc.x)
                let ty = 2 * pInv * (pc.y - p0.y) + 2 * p * (p1.y - pc.y)
                let m = sqrt(tx * tx + ty * ty)
                return (CGPoint(x: x, y: y), CGPoint(x: -ty / m, y: tx / m))
            }))
            segments.append((nh - nr * 2, { t in (CGPoint(x: rect.midX + nw/2, y: rect.minY + nh - nr - t), CGPoint(x: -1, y: 0)) }))
            segments.append((qLen, { t in
                let p = t / qLen
                let pInv = 1.0 - p
                let p0 = CGPoint(x: rect.midX + nw/2, y: rect.minY + nr)
                let pc = CGPoint(x: rect.midX + nw/2, y: rect.minY)
                let p1 = CGPoint(x: rect.midX + nw/2 + nr, y: rect.minY)
                let x = pInv * pInv * p0.x + 2 * pInv * p * pc.x + p * p * p1.x
                let y = pInv * pInv * p0.y + 2 * pInv * p * pc.y + p * p * p1.y
                let tx = 2 * pInv * (pc.x - p0.x) + 2 * p * (p1.x - pc.x)
                let ty = 2 * pInv * (pc.y - p0.y) + 2 * p * (p1.y - pc.y)
                let m = sqrt(tx * tx + ty * ty)
                return (CGPoint(x: x, y: y), CGPoint(x: -ty / m, y: tx / m))
            }))
        }
 else {
            segments.append((nw + nr * 2, { t in (CGPoint(x: rect.midX - nw/2 - nr + t, y: rect.minY), CGPoint(x: 0, y: 1)) }))
        }
        
        let sTopR = (w - nw) / 2.0 - tr - nr
        segments.append((sTopR, { t in (CGPoint(x: rect.midX + nw/2 + nr + t, y: rect.minY), CGPoint(x: 0, y: 1)) }))
        
        let d1 = segments.reduce(0) { $0 + $1.0 }
        
        if tr > 0 {
            segments.append((arcLen, { t in
                let ang = -.pi/2 + (t/arcLen) * (.pi/2)
                return (CGPoint(x: rect.maxX - tr + cos(ang)*tr, y: rect.minY + tr + sin(ang)*tr), CGPoint(x: -cos(ang), y: -sin(ang)))
            }))
        }
        
        segments.append((h - tr - br, { t in (CGPoint(x: rect.maxX, y: rect.minY + tr + t), CGPoint(x: -1, y: 0)) }))
        
        let d2 = segments.reduce(0) { $0 + $1.0 }
        
        if br > 0 {
            segments.append((arcLen, { t in
                let ang = (t/arcLen) * (.pi/2)
                return (CGPoint(x: rect.maxX - br + cos(ang)*br, y: rect.maxY - br + sin(ang)*br), CGPoint(x: -cos(ang), y: -sin(ang)))
            }))
        }
        
        segments.append((w - br - bl, { t in (CGPoint(x: rect.maxX - br - t, y: rect.maxY), CGPoint(x: 0, y: -1)) }))
        
        let d3 = segments.reduce(0) { $0 + $1.0 }
        
        if bl > 0 {
            segments.append((arcLen, { t in
                let ang = .pi/2 + (t/arcLen) * (.pi/2)
                return (CGPoint(x: rect.minX + bl + cos(ang)*bl, y: rect.maxY - bl + sin(ang)*bl), CGPoint(x: -cos(ang), y: -sin(ang)))
            }))
        }
        
        segments.append((h - bl - tl, { t in (CGPoint(x: rect.minX, y: rect.maxY - bl - t), CGPoint(x: 1, y: 0)) }))
        
        
        if tl > 0 {
            segments.append((arcLen, { t in
                let ang = .pi + (t/arcLen) * (.pi/2)
                return (CGPoint(x: rect.minX + tl + cos(ang)*tl, y: rect.minY + tl + sin(ang)*tl), CGPoint(x: -cos(ang), y: -sin(ang)))
            }))
        }
        
        let total = segments.reduce(0) { $0 + $1.0 }
        
        let d4 = total - (tl > 0 ? arcLen : 0)
        let tlMid = d4 + (tl > 0 ? arcLen / 2.0 : 0)
        let trMid = d1 + (tr > 0 ? arcLen / 2.0 : 0)
        let brMid = d2 + (br > 0 ? arcLen / 2.0 : 0)
        let blMid = d3 + (bl > 0 ? arcLen / 2.0 : 0)
        
        return Geometry(total: total, c1: 0, c2: d1, c3: d2, c4: d3, cornerMidpoints: [tlMid, trMid, brMid, blMid], segments: segments)
    }
    
    private func pointAt(distance d: CGFloat, geo: Geometry) -> (CGPoint, CGPoint) {
        let perimeter = geo.total
        var curr = d.truncatingRemainder(dividingBy: perimeter)
        if curr < 0 { curr += perimeter }
        
        var accum: CGFloat = 0
        for seg in geo.segments {
            if curr < accum + seg.0 {
                return seg.1(curr - accum)
            }
            accum += seg.0
        }
        return geo.segments.last!.1(geo.segments.last!.0)
    }
    
    private func renderFractalBloom(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let geo = getGeometry(rect: rect)
            let corners = geo.cornerMidpoints
            
            for (i, cornerOffset) in corners.enumerated() {
                let count = 5 + Int(bass * 6)
                for j in 0..<count {
                    let seed = Double(i * 17 + j)
                    let phase = (time * Double(speed) * 0.5 * (1.0 + Double(j) * 0.07) + seed).truncatingRemainder(dividingBy: 1.0)
                    let maxTravel = geo.total * 0.25 * state.spread
                    let travel = CGFloat(phase) * maxTravel
                    
                    let segmentCount = 4 + Int(mid * 3)
                    for k in 0..<segmentCount {
                        let kOffset = travel + CGFloat(k) * 22.0 * (1.0 + bass)
                        let life = kOffset / (maxTravel + 60)
                        
                        if life < 1.0 {
                            let length = 80.0 * (1.0 + high) * (1.0 - life)
                            if length > 2.0 {
                                let ptsCW = pointsAlongGeo(start: cornerOffset + kOffset, length: length, geo: geo)
                                if ptsCW.count > 1 {
                                    var path = Path()
                                    path.addLines(pts: ptsCW)
                                    let opacity = Double(1.0 - life) * (0.85 + Double(high) * 0.15)
                                    let lw = thickness * (3.0 + bass * 5.0) * (1.0 - life)
                                    subContext.stroke(path, with: .color(colors[j % colors.count].opacity(opacity)), style: .init(lineWidth: lw, lineCap: .round))
                                }
                                
                                let ptsCCW = pointsAlongGeo(start: cornerOffset - kOffset - length, length: length, geo: geo)
                                if ptsCCW.count > 1 {
                                    var path = Path()
                                    path.addLines(pts: ptsCCW)
                                    let opacity = Double(1.0 - life) * (0.85 + Double(high) * 0.15)
                                    let lw = thickness * (3.0 + bass * 5.0) * (1.0 - life)
                                    subContext.stroke(path, with: .color(colors[j % colors.count].opacity(opacity)), style: .init(lineWidth: lw, lineCap: .round))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func renderFluidCascade(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let geo = getGeometry(rect: rect)
            let bottomCenter = geo.c3 + (geo.c4 - geo.c3) / 2.0
            let lineCount = 18 + Int(bass * 15)
            
            for i in 0..<lineCount {
                let seed = Double(i) * 0.777
                let xOffset = (CGFloat(i) / CGFloat(lineCount) - 0.5) * rect.width
                let startPos = bottomCenter + xOffset
                
                let phase = (time * Double(speed) * 0.8 + seed).truncatingRemainder(dividingBy: 1.0)
                let maxDist = geo.total * 0.7 * state.spread
                let travel = CGFloat(phase) * maxDist
                
                let wave = sin(time * 6.0 + Double(i) * 0.9) * 30.0 * Double(mid)
                
                let segments = 6 + Int(bass * 6)
                for k in 0..<segments {
                    let kOffset = travel + CGFloat(k) * 25.0 * (1.0 + bass)
                    let life = kOffset / (maxDist + 50)
                    if life < 1.0 {
                        let len = 70.0 * (1.0 + mid) * (1.0 - life)
                        if len > 2.0 {
                            let upL = startPos - kOffset + CGFloat(wave)
                            let upR = startPos + kOffset - CGFloat(wave)
                            
                            for p in [upL, upR] {
                                let pts = pointsAlongGeo(start: p, length: len, geo: geo)
                                if pts.count > 1 {
                                    var path = Path()
                                    path.addLines(pts: pts)
                                    let op = Double(1.0 - life) * (0.8 + Double(bass) * 0.2)
                                    let lw = thickness * (2.0 + bass * 5.0) * (1.0 - life)
                                    subContext.stroke(path, with: .color(colors[i % colors.count].opacity(op)), style: .init(lineWidth: lw, lineCap: .round))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func renderRhythmicTides(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let geo = getGeometry(rect: rect)
            let ripples = 10 + Int(mid * 12)
            
            for i in 0..<ripples {
                let seed = Double(i) * 5.67
                let base = (time * Double(speed) * 0.2 + seed).truncatingRemainder(dividingBy: 1.0) * Double(geo.total)
                let maxLen = geo.total * 0.4 * state.spread
                
                for k in 0..<6 {
                    let prog = (Double(time * Double(speed) * 0.35) + Double(k)/6.0).truncatingRemainder(dividingBy: 1.0)
                    let currentOffset = CGFloat(prog) * maxLen
                    
                    let start = CGFloat(base) + currentOffset
                    let (p, _) = pointAt(distance: start, geo: geo)
                    let weight = 1.0 - (p.y / rect.height)
                    
                    let len = 40.0 * (0.5 + high) * (1.0 - prog) * (0.5 + weight * 0.5)
                    if len > 2.0 {
                        let pts = pointsAlongGeo(start: start, length: len, geo: geo)
                        if pts.count > 1 {
                            var path = Path()
                            path.addLines(pts: pts)
                            let op = Double(1.0 - prog) * (0.7 + Double(bass) * 0.3)
                            let lw = thickness * (2.0 + bass * 6.0) * (0.5 + weight)
                            subContext.stroke(path, with: .color(colors[i % colors.count].opacity(op)), style: .init(lineWidth: lw, lineCap: .round))
                        }
                    }
                }
            }
        }
    }

    private func renderVerticalFountain(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let geo = getGeometry(rect: rect)
            let origins = [geo.c2 / 2.0, geo.c3 + (geo.c4 - geo.c3) / 2.0]
            renderOverlappingBlooms(context: subContext, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, colors: colors, time: time, speed: speed, geo: geo, origins: origins, reachFactor: 0.12)
        }
    }

    private func renderSideFountain(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let geo = getGeometry(rect: rect)
            let leftOrigin = geo.c4 + (geo.total - geo.c4) / 2.0
            let rightOrigin = geo.c2 + (geo.c3 - geo.c2) / 2.0
            renderOverlappingBlooms(context: subContext, rect: rect, thickness: thickness, bass: bass, mid: mid, high: high, colors: colors, time: time, speed: speed, geo: geo, origins: [leftOrigin, rightOrigin], reachFactor: 0.15)
        }
    }

    private func renderOverlappingBlooms(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, colors: [Color], time: Double, speed: CGFloat, geo: Geometry, origins: [CGFloat], reachFactor: CGFloat, forceDir: CGFloat? = nil) {
        let s = Double(speed)
        for (i, origin) in origins.enumerated() {
            let count = 12 + Int(bass * 14)
            for j in 0..<count {
                let seed = Double(i * 197 + j * 83)
                let pSpeed = 0.25 + (seed.truncatingRemainder(dividingBy: 100) / 100.0) * 0.45
                let phase = (time * s * pSpeed + (seed / 777.0)).truncatingRemainder(dividingBy: 1.0)
                
                let spray = 0.4 + (sin(seed * 0.5) * 0.6)
                let maxReach = geo.total * reachFactor * state.spread * CGFloat(spray)
                let reach = CGFloat(pow(phase, 0.75)) * maxReach
                let len = (15.0 + 45.0 * (seed.truncatingRemainder(dividingBy: 1.0))) * (1.0 - phase) * (1.0 + mid)
                
                if len > 1.0 {
                    let dirs: [CGFloat] = forceDir != nil ? [forceDir!] : [1.0, -1.0]
                    for dir in dirs {
                        let start = origin + dir * reach - (dir < 0 ? len : 0)
                        let pts = pointsAlongGeo(start: start, length: len, geo: geo)
                        if pts.count > 1 {
                            var path = Path()
                            path.addLines(pts: pts)
                            let op = Double(1.0 - phase) * (0.75 + Double(high) * 0.25)
                            let lw = thickness * (2.2 + bass * 7.5) * (1.0 - CGFloat(phase))
                            context.stroke(path, with: .color(colors[j % colors.count].opacity(op)), style: .init(lineWidth: lw, lineCap: .round))
                        }
                    }
                }
            }
        }
    }
    
    private func renderVertexBloom(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let geo = getGeometry(rect: rect)
            let corners = geo.cornerMidpoints
            let s = Double(speed)
            
            for (i, cornerOffset) in corners.enumerated() {
                let bloomCount = 12 + Int(bass * 15)
                for j in 0..<bloomCount {
                    let seed = Double(i * 131 + j * 79)
                    let pSpeed = 0.2 + (seed.truncatingRemainder(dividingBy: 100) / 100.0) * 0.4
                    let phase = (time * s * pSpeed + (seed / 1000.0)).truncatingRemainder(dividingBy: 1.0)
                    
                    let pSpread = 0.5 + (sin(seed) * 0.5)
                    let maxReach = geo.total * (0.05 + 0.1 * pSpread) * state.spread
                    let currentReach = CGFloat(pow(phase, 0.7)) * maxReach
                    
                    let length = (20.0 + 40.0 * seed.truncatingRemainder(dividingBy: 1.0)) * (1.0 - phase) * (1.0 + mid)
                    
                    if length > 2.0 {
                        let ptsCW = pointsAlongGeo(start: cornerOffset + currentReach, length: CGFloat(length), geo: geo)
                        if ptsCW.count > 1 {
                            var path = Path()
                            path.addLines(pts: ptsCW)
                            let op = Double(1.0 - phase) * (0.7 + Double(high) * 0.3)
                            let w = thickness * (2.0 + bass * 8.0) * (1.0 - CGFloat(phase))
                            subContext.stroke(path, with: .color(colors[j % colors.count].opacity(op)), style: .init(lineWidth: w, lineCap: .round))
                        }
                        
                        let ptsCCW = pointsAlongGeo(start: cornerOffset - currentReach - CGFloat(length), length: CGFloat(length), geo: geo)
                        if ptsCCW.count > 1 {
                            var path = Path()
                            path.addLines(pts: ptsCCW)
                            let op = Double(1.0 - phase) * (0.7 + Double(high) * 0.3)
                            let w = thickness * (2.0 + bass * 8.0) * (1.0 - CGFloat(phase))
                            subContext.stroke(path, with: .color(colors[j % colors.count].opacity(op)), style: .init(lineWidth: w, lineCap: .round))
                        }
                    }
                }
            }
        }
    }
    
    private func pointsAlongGeo(start: CGFloat, length: CGFloat, geo: Geometry) -> [CGPoint] {
        var pts: [CGPoint] = []
        let step: CGFloat = 1.0
        for d in stride(from: 0, through: length + 0.5, by: step) {
            pts.append(pointAt(distance: start + d, geo: geo).0)
        }
        return pts
    }
    
    private func perimeterLength(rect: CGRect) -> CGFloat {
        return getGeometry(rect: rect).total
    }
    
    private func edgePointAndNormal(at distance: CGFloat, rect: CGRect) -> (CGPoint, CGPoint) {
        return pointAt(distance: distance, geo: getGeometry(rect: rect))
    }
    
    private func snowflakePath(center: CGPoint, size: CGFloat, rotation: CGFloat) -> Path {
        var path = Path()
        let arms = 6
        for i in 0..<arms {
            let angle = CGFloat(i) * 2.0 * .pi / CGFloat(arms) + rotation
            let end = CGPoint(x: center.x + cos(angle) * size, y: center.y + sin(angle) * size)
            path.move(to: center)
            path.addLine(to: end)
            
            let armDir = CGPoint(x: cos(angle), y: sin(angle))
            let sideDir = CGPoint(x: -sin(angle), y: cos(angle))
            
            for j in 1...2 {
                let pos = center.adding(armDir.scaled(by: size * CGFloat(j) / 2.0))
                let branchLen = size * 0.3
                path.move(to: pos)
                path.addLine(to: pos.adding(sideDir.scaled(by: branchLen)).adding(armDir.scaled(by: -branchLen)))
                path.move(to: pos)
                path.addLine(to: pos.adding(sideDir.scaled(by: -branchLen)).adding(armDir.scaled(by: -branchLen)))
            }
        }
        return path
    }
    
    private func createRectPath(currentRect: CGRect, currentRadius: CGFloat, nw: CGFloat? = nil, nh: CGFloat? = nil) -> Path {
        var p = Path()
        let tl = state.useRoundedTop ? currentRadius : 0
        let tr = state.useRoundedTop ? currentRadius : 0
        let bl = state.useRoundedBottom ? currentRadius : 0
        let br = state.useRoundedBottom ? currentRadius : 0
        
        p.move(to: CGPoint(x: currentRect.minX + tl, y: currentRect.minY))
        
        if state.useNotch {
            let nw = nw ?? state.notchWidth
            let nh = nh ?? state.notchHeight
            let nr: CGFloat = 8.0
            
            p.addLine(to: CGPoint(x: currentRect.midX - nw/2 - nr, y: currentRect.minY))
            p.addQuadCurve(to: CGPoint(x: currentRect.midX - nw/2, y: currentRect.minY + nr), control: CGPoint(x: currentRect.midX - nw/2, y: currentRect.minY))
            p.addLine(to: CGPoint(x: currentRect.midX - nw/2, y: currentRect.minY + nh - nr))
            p.addQuadCurve(to: CGPoint(x: currentRect.midX - nw/2 + nr, y: currentRect.minY + nh), control: CGPoint(x: currentRect.midX - nw/2, y: currentRect.minY + nh))
            p.addLine(to: CGPoint(x: currentRect.midX + nw/2 - nr, y: currentRect.minY + nh))
            p.addQuadCurve(to: CGPoint(x: currentRect.midX + nw/2, y: currentRect.minY + nh - nr), control: CGPoint(x: currentRect.midX + nw/2, y: currentRect.minY + nh))
            p.addLine(to: CGPoint(x: currentRect.midX + nw/2, y: currentRect.minY + nr))
            p.addQuadCurve(to: CGPoint(x: currentRect.midX + nw/2 + nr, y: currentRect.minY), control: CGPoint(x: currentRect.midX + nw/2, y: currentRect.minY))
        }
        
        p.addLine(to: CGPoint(x: currentRect.maxX - tr, y: currentRect.minY))
        if tr > 0 { p.addArc(center: CGPoint(x: currentRect.maxX - tr, y: currentRect.minY + tr), radius: tr, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false) }
        else { p.addLine(to: CGPoint(x: currentRect.maxX, y: currentRect.minY)) }
        
        p.addLine(to: CGPoint(x: currentRect.maxX, y: currentRect.maxY - br))
        if br > 0 { p.addArc(center: CGPoint(x: currentRect.maxX - br, y: currentRect.maxY - br), radius: br, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false) }
        else { p.addLine(to: CGPoint(x: currentRect.maxX, y: currentRect.maxY)) }
        
        p.addLine(to: CGPoint(x: currentRect.minX + bl, y: currentRect.maxY))
        if bl > 0 { p.addArc(center: CGPoint(x: currentRect.minX + bl, y: currentRect.maxY - bl), radius: bl, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false) }
        else { p.addLine(to: CGPoint(x: currentRect.minX, y: currentRect.maxY)) }
        
        p.addLine(to: CGPoint(x: currentRect.minX, y: currentRect.minY + tl))
        if tl > 0 { p.addArc(center: CGPoint(x: currentRect.minX + tl, y: currentRect.minY + tl), radius: tl, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false) }
        else { p.addLine(to: CGPoint(x: currentRect.minX, y: currentRect.minY)) }
        
        p.closeSubpath()
        return p
    }

    private func edgePath(rect: CGRect, thickness: CGFloat) -> Path {
        let radius = state.cornerRadius
        var path = Path()
        
        path.addPath(createRectPath(currentRect: rect, currentRadius: radius))
        
        let innerNW = state.useNotch ? state.notchWidth + 2 * thickness : state.notchWidth
        let innerNH = state.notchHeight
        
        path.addPath(createRectPath(currentRect: rect.insetBy(dx: thickness, dy: thickness), 
                                  currentRadius: max(0, radius - thickness),
                                  nw: innerNW,
                                  nh: innerNH))
        
        return path
    }
    
    private func pointsAlongRect(rect: CGRect, startOffset: CGFloat, length: CGFloat) -> [CGPoint] {
        let geo = getGeometry(rect: rect)
        var pts: [CGPoint] = []
        let step: CGFloat = 3.0
        for d in stride(from: 0, through: length, by: step) {
            pts.append(pointAt(distance: startOffset + d, geo: geo).0)
        }
        return pts
    }
}

extension Path {
    mutating func addLines(pts points: [CGPoint]) {
        guard !points.isEmpty else { return }
        move(to: points[0])
        for i in 1..<points.count {
            addLine(to: points[i])
        }
    }
}

extension CGPoint {
    func adding(_ other: CGPoint) -> CGPoint { CGPoint(x: x + other.x, y: y + other.y) }
    func scaled(by factor: CGFloat) -> CGPoint { CGPoint(x: x * factor, y: y * factor) }
}

extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
