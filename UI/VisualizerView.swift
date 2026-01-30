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
        guard state.isEnabled else { return }
        
        let rect = CGRect(origin: .zero, size: size)
        let thickness = state.thickness
        let baseBass = max(0.3, CGFloat(state.bassLevel)) * state.bassReactivity
        let baseMid = max(0.3, CGFloat(state.midLevel)) * state.midReactivity
        let baseHigh = max(0.3, CGFloat(state.highLevel)) * state.highReactivity
        let bass = state.audioReactiveMode == .disabled ? 0.5 : baseBass
        let mid = state.audioReactiveMode == .disabled ? 0.5 : baseMid
        let high = state.audioReactiveMode == .disabled ? 0.5 : baseHigh
        let intensity = max(0.3, state.effectiveIntensity)
        let speed = state.animationSpeed
        let colors = [state.color1, state.color2, state.color3]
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
            subContext.clip(to: edgePath(rect: rect, thickness: thickness + bass * 10), style: .init(eoFill: true))
            
            var topPath = Path()
            var bottomPath = Path()
            var leftPath = Path()
            var rightPath = Path()
            
            let tickCount = 32
            
            for i in 0..<tickCount {
                let val = CGFloat(state.frequencyData[i]) * 40 * (1.0 + bass * 0.5)
                let beatBoost: CGFloat = beat ? 1.3 : 1.0
                let height = val * beatBoost * state.spread
                
                let xTop = rect.width * CGFloat(i) / CGFloat(tickCount)
                topPath.move(to: CGPoint(x: xTop, y: 0))
                topPath.addLine(to: CGPoint(x: xTop, y: height))
                
                let xBottom = rect.width * CGFloat(tickCount - 1 - i) / CGFloat(tickCount)
                bottomPath.move(to: CGPoint(x: xBottom, y: rect.height))
                bottomPath.addLine(to: CGPoint(x: xBottom, y: rect.height - height))
                
                let yLeft = rect.height * CGFloat(i) / CGFloat(tickCount)
                leftPath.move(to: CGPoint(x: 0, y: yLeft))
                leftPath.addLine(to: CGPoint(x: height * 0.7, y: yLeft))
                
                let yRight = rect.height * CGFloat(tickCount - 1 - i) / CGFloat(tickCount)
                rightPath.move(to: CGPoint(x: rect.width, y: yRight))
                rightPath.addLine(to: CGPoint(x: rect.width - height * 0.7, y: yRight))
            }
            
            let gradient = GraphicsContext.Shading.linearGradient(Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: rect.width, y: 0))
            let lineWidth: CGFloat = 2.0 + bass * 2.0
            subContext.stroke(topPath, with: gradient, lineWidth: lineWidth)
            subContext.stroke(bottomPath, with: gradient, lineWidth: lineWidth)
            subContext.stroke(leftPath, with: gradient, lineWidth: lineWidth)
            subContext.stroke(rightPath, with: gradient, lineWidth: lineWidth)
        }
    }
    
    private func renderOceanSurge(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            subContext.clip(to: edgePath(rect: rect, thickness: thickness + bass * 5), style: .init(eoFill: true))
            
            for layer in 0..<3 {
                var path = Path()
                let layerOffset = Double(layer) * 0.3
                let amplitude = 15 * Double(bass) * Double(state.spread) + 5
                let frequency = 0.03 + Double(mid) * 0.02
                let waveSpeed = time * Double(speed) * 3.0 * Double(directionMultiplier()) + layerOffset
                
                path.move(to: CGPoint(x: 0, y: thickness/2))
                for x in stride(from: 0, through: rect.width, by: 3) {
                    let y = sin(Double(x) * frequency + waveSpeed) * amplitude * (beat ? 1.5 : 1.0)
                    path.addLine(to: CGPoint(x: x, y: thickness/2 + CGFloat(y)))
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
            // Seed a consistent random generator for stateless rendering
            // In a real game engine we'd update state, but here we derive state from time & index
            let particleCount = 80
            
            // Audio mods
            let audioSpeedMod = 1.0 + Double(intensity) * 2.0
            let audioSizeMod = 1.0 + CGFloat(bass) * 1.5
            
            for i in 0..<particleCount {
                // Pseudo-random properties based on index
                let seed = Double(i) * 13.37
                
                // Position logic
                // x: Scattered across width with some sine drift
                let initialX = CGFloat((seed * 100.0).truncatingRemainder(dividingBy: Double(rect.width)))
                let driftSpeed = 0.5 + (seed.truncatingRemainder(dividingBy: 1.0)) * 0.5
                let xDrift = CGFloat(sin(time * driftSpeed + seed)) * 30.0 * (1.0 + mid)
                let x = (initialX + xDrift).truncatingRemainder(dividingBy: rect.width)
                let finalX = x < 0 ? x + rect.width : x
                
                // y: Falling down
                let fallSpeed = 30.0 + (seed.truncatingRemainder(dividingBy: 40.0)) // Base speed
                let y = CGFloat(((time * Double(speed) * audioSpeedMod * fallSpeed) + seed * 50.0).truncatingRemainder(dividingBy: Double(rect.height)))
                
                // Appearance
                let sizeSeed = (Int(seed) % 3)
                let isFlake = sizeSeed == 0
                let baseSize = isFlake ? 12.0 : 4.0
                let size = baseSize * audioSizeMod * CGFloat(0.8 + (seed.truncatingRemainder(dividingBy: 0.4)))
                
                let opacity = 0.4 + (seed.truncatingRemainder(dividingBy: 0.4)) + Double(high) * 0.3
                let color = colors[i % colors.count].opacity(opacity)
                
                if isFlake {
                    let rotation = Angle.degrees(time * 50.0 * (i % 2 == 0 ? 1.0 : -1.0) + seed)
                    let path = snowflakePath(center: CGPoint(x: finalX, y: y), size: size, rotation: CGFloat(rotation.radians))
                    subContext.stroke(path, with: .color(color), lineWidth: 1.5)
                } else {
                    subContext.fill(Path(ellipseIn: CGRect(x: finalX - size/2, y: y - size/2, width: size, height: size)), with: .color(color))
                }
            }
        }
    }
    
    private func renderEtherealMorph(context: GraphicsContext, rect: CGRect, thickness: CGFloat, bass: CGFloat, mid: CGFloat, high: CGFloat, intensity: CGFloat, colors: [Color], time: Double, speed: CGFloat, beat: Bool) {
        context.drawLayer { subContext in
            let clipThickness = thickness + bass * 10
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
            subContext.clip(to: edgePath(rect: rect, thickness: thickness + bass * 8), style: .init(eoFill: true))
            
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
    
    private func perimeterLength(rect: CGRect) -> CGFloat {
        var perimeter = (rect.width + rect.height) * 2
        if state.useNotch { perimeter += 2 * state.notchHeight }
        return perimeter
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
    
    private func createRectPath(currentRect: CGRect, currentRadius: CGFloat) -> Path {
        var p = Path()
        let tl = state.useRoundedTop ? currentRadius : 0
        let tr = state.useRoundedTop ? currentRadius : 0
        let bl = state.useRoundedBottom ? currentRadius : 0
        let br = state.useRoundedBottom ? currentRadius : 0
        
        p.move(to: CGPoint(x: currentRect.minX + tl, y: currentRect.minY))
        
        if state.useNotch {
            let nw = state.notchWidth
            let nh = state.notchHeight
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
        path.addPath(createRectPath(currentRect: rect.insetBy(dx: thickness, dy: thickness), currentRadius: max(0, radius - thickness)))
        
        return path
    }
    
    private func pointsAlongRect(rect: CGRect, startOffset: CGFloat, length: CGFloat) -> [CGPoint] {
        var points: [CGPoint] = []
        let w = rect.width
        let h = rect.height
        
        var perimeter = (w + h) * 2
        let nw = state.notchWidth
        let nh = state.notchHeight
        if state.useNotch { perimeter += 2 * nh }
        
        for d in stride(from: 0, through: length, by: 4) {
            let curr = (startOffset + d).truncatingRemainder(dividingBy: perimeter)
            
            if state.useNotch {
                let s1 = w/2 - nw/2
                let s2 = s1 + nh
                let s3 = s2 + nw
                let s4 = s3 + nh
                let s5 = w + 2 * nh
                
                if curr < s1 {
                    points.append(CGPoint(x: curr, y: 0))
                } else if curr < s2 {
                    points.append(CGPoint(x: s1, y: curr - s1))
                } else if curr < s3 {
                    points.append(CGPoint(x: s1 + (curr - s2), y: nh))
                } else if curr < s4 {
                    points.append(CGPoint(x: s1 + nw, y: nh - (curr - s3)))
                } else if curr < s5 {
                    points.append(CGPoint(x: (w/2 + nw/2) + (curr - s4), y: 0))
                } else if curr < s5 + h {
                    points.append(CGPoint(x: w, y: curr - s5))
                } else if curr < s5 + h + w {
                    points.append(CGPoint(x: w - (curr - (s5 + h)), y: h))
                } else {
                    points.append(CGPoint(x: 0, y: h - (curr - (s5 + h + w))))
                }
            } else {
                if curr < w {
                    points.append(CGPoint(x: curr, y: 0))
                } else if curr < w + h {
                    points.append(CGPoint(x: w, y: curr - w))
                } else if curr < w * 2 + h {
                    points.append(CGPoint(x: w - (curr - (w + h)), y: h))
                } else {
                    points.append(CGPoint(x: 0, y: h - (curr - (w * 2 + h))))
                }
            }
        }
        return points
    }
}

extension CGPoint {
    func adding(_ other: CGPoint) -> CGPoint { CGPoint(x: x + other.x, y: y + other.y) }
    func scaled(by factor: CGFloat) -> CGPoint { CGPoint(x: x * factor, y: y * factor) }
}

extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
