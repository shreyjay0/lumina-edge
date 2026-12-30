import SwiftUI
import Combine

enum AnimationPattern: String, CaseIterable, Identifiable {
    case fluidCascade = "Fluid Cascade"
    case rhythmicTides = "Rhythmic Tides"
    case verticalFountain = "Vertical Fountain"
    case sideFountain = "Side Fountain"
    case fractalBloom = "Fractal Bloom"
    case vertexBloom = "Vertex Bloom"
    case nebulaExpansion = "Nebula expansion"
    case solarFlare = "Solar flare"
    case neonTracer = "Neon tracer"
    case echoWaves = "Echo waves"
    case lateralPulse = "Lateral pulse"
    case streamLine = "Streamline"
    case sideDrift = "Side drift"
    case spectrumTicks = "Spectrum Ticks"
    case oceanSurge = "Ocean surge"
    case liquidOrbs = "Liquid Orbs"
    case frostFall = "Frost Fall"
    case etherealMorph = "Ethereal Morph"
    case digitalMatrix = "Digital Matrix"
    case particleNexus = "Particle Nexus"
    case cosmicVortex = "Cosmic Vortex"
    
    var id: String { self.rawValue }
}

enum AnimationDirection: String, CaseIterable, Identifiable {
    case clockwise = "Clockwise"
    case counterClockwise = "Counter-clockwise"
    case centerOut = "Center out"
    case edgesIn = "Edges in"
    
    var id: String { self.rawValue }
}

enum AudioReactiveMode: String, CaseIterable, Identifiable {
    case alwaysOn = "Always on"
    case disabled = "Disabled"
    
    var id: String { self.rawValue }
}

struct ColorPreset: Identifiable {
    let id = UUID()
    let colors: [Color]
}

class VisualizerState: ObservableObject {
    var rhythm = Rhythm()
    @Published var visualDelay = UserDefaults.standard.double(forKey: "visualDelay") {
        didSet { defaults.set(visualDelay, forKey: "visualDelay") }
    }
    @Published var batteryAware = UserDefaults.standard.object(forKey: "batteryAware") as? Bool ?? true {
        didSet { defaults.set(batteryAware, forKey: "batteryAware") }
    }
    @Published var conserving = false
    @Published var active = false
    @Published var captureStatus = "Connecting to system audio…"
    var beginSession: (StageMode) -> Void = { _ in }
    var retryCapture: () -> Void = {}
    @Published var scene = ScenePreset()
    @Published var output = "main"
    @Published var blackout = false
    @Published var flashes = false
    @Published var reduced = UserDefaults.standard.bool(forKey: "stageReduced") {
        didSet { defaults.set(reduced, forKey: "stageReduced") }
    }
    @Published var limit = UserDefaults.standard.object(forKey: "stageLimit") as? Double ?? 0.75 {
        didSet { defaults.set(limit, forKey: "stageLimit") }
    }
    @Published var shows = (try? JSONDecoder().decode([ScenePreset].self,
        from: UserDefaults.standard.data(forKey: "shows") ?? Data())) ?? [] {
        didSet { defaults.set(try? JSONEncoder().encode(shows), forKey: "shows") }
    }
    @Published var playing: StageMode? = nil
    var running: Bool { playing != nil }
    var immersive: Bool { running && playing != .ambient }

    private var cancellables = Set<AnyCancellable>()
    private let defaults = UserDefaults.standard

    @Published var color1: Color
    @Published var color2: Color
    @Published var color3: Color
    
    @Published var thickness: CGFloat
    @Published var blurRadius: CGFloat
    @Published var cornerRadius: CGFloat
    @Published var pattern: AnimationPattern
    @Published var isEnabled: Bool
    @Published var isAnimationStopped: Bool
    @Published var particleOrigin: CGFloat
    @Published var useRoundedTop: Bool
    @Published var useRoundedBottom: Bool
    @Published var useNotch: Bool
    @Published var notchWidth: CGFloat
    @Published var notchHeight: CGFloat
    
    @Published var isGlowEnabled: Bool
    @Published var glowWidth: CGFloat
    
    @Published var animationSpeed: CGFloat
    @Published var direction: AnimationDirection
    @Published var spread: CGFloat
    @Published var segmentLength: CGFloat
    @Published var audioReactiveMode: AudioReactiveMode
    @Published var bassReactivity: CGFloat
    @Published var midReactivity: CGFloat
    @Published var highReactivity: CGFloat
    
    // Main-thread samples are read by the animation timelines. Publishing each
    // scalar separately would invalidate every settings and overlay view.
    var audioIntensity: Float = 0.0
    var frequencyData: [Float] = Array(repeating: 0.0, count: 32)
    var bassLevel: Float = 0.0
    var midLevel: Float = 0.0
    var highLevel: Float = 0.0
    var beatDetected: Bool = false
    var smoothedIntensity: Float = 0.0
    
    var hasActiveAudio: Bool {
        return smoothedIntensity > 0.0005
    }
    
    var effectiveIntensity: CGFloat {
        switch audioReactiveMode {
        case .alwaysOn:
            return max(0.3, CGFloat(smoothedIntensity))
        // case .onlyWithAudio:
        //    return hasActiveAudio ? CGFloat(smoothedIntensity) : 0.0
        case .disabled:
            return 0.5
        }
    }
    
    var shouldAnimate: Bool {
        switch audioReactiveMode {
        case .alwaysOn:
            return true
        // case .onlyWithAudio:
        //    return hasActiveAudio
        case .disabled:
            return true
        }
    }
    
    init() {
        self.color1 = Color(hex: defaults.string(forKey: "color1") ?? "") ?? .pink
        self.color2 = Color(hex: defaults.string(forKey: "color2") ?? "") ?? .purple
        self.color3 = Color(hex: defaults.string(forKey: "color3") ?? "") ?? .blue
        
        self.thickness = defaults.object(forKey: "thickness") as? CGFloat ?? 1.0
        self.blurRadius = defaults.object(forKey: "blurRadius") as? CGFloat ?? 5.0
        self.cornerRadius = defaults.object(forKey: "cornerRadius") as? CGFloat ?? 24.0
        self.pattern = AnimationPattern(rawValue: defaults.string(forKey: "pattern") ?? "") ?? .fractalBloom
        self.isEnabled = defaults.object(forKey: "isEnabled") as? Bool ?? true
        self.particleOrigin = defaults.object(forKey: "particleOrigin") as? CGFloat ?? 0.5
        let screen = NSScreen.main
        let screenWidth = screen?.frame.width ?? 1440
        let safeTop = screen?.safeAreaInsets.top ?? 0
        let hasHardwareNotch = safeTop > 0
        
        self.useRoundedTop = defaults.object(forKey: "useRoundedTop") as? Bool ?? true
        self.useRoundedBottom = defaults.object(forKey: "useRoundedBottom") as? Bool ?? true
        self.useNotch = defaults.object(forKey: "useNotch") as? Bool ?? hasHardwareNotch
        self.notchWidth = defaults.object(forKey: "notchWidth") as? CGFloat ?? (screenWidth < 1500 ? 180.0 : 210.0)
        self.notchHeight = defaults.object(forKey: "notchHeight") as? CGFloat ?? (hasHardwareNotch ? safeTop : 32.0)
        
        self.isGlowEnabled = defaults.object(forKey: "isGlowEnabled") as? Bool ?? false
        self.glowWidth = defaults.object(forKey: "glowWidth") as? CGFloat ?? 12.0
        
        self.isAnimationStopped = defaults.object(forKey: "isAnimationStopped") as? Bool ?? false
        self.animationSpeed = defaults.object(forKey: "animationSpeed") as? CGFloat ?? 1.0
        self.direction = AnimationDirection(rawValue: defaults.string(forKey: "direction") ?? "") ?? .clockwise
        self.spread = defaults.object(forKey: "spread") as? CGFloat ?? 0.5
        self.segmentLength = defaults.object(forKey: "segmentLength") as? CGFloat ?? 0.5
        self.bassReactivity = defaults.object(forKey: "bassReactivity") as? CGFloat ?? 1.0
        self.midReactivity = defaults.object(forKey: "midReactivity") as? CGFloat ?? 0.7
        self.highReactivity = defaults.object(forKey: "highReactivity") as? CGFloat ?? 0.5
        
        let modeStr = defaults.string(forKey: "audioReactiveMode") ?? ""
        var mode = AudioReactiveMode(rawValue: modeStr) ?? .alwaysOn
        if modeStr == "Only with audio" { mode = .alwaysOn }
        self.audioReactiveMode = mode
        
        setupPersistence()
    }
    
    private func setupPersistence() {
        $color1.sink { self.defaults.set($0.toHex(), forKey: "color1") }.store(in: &cancellables)
        $color2.sink { self.defaults.set($0.toHex(), forKey: "color2") }.store(in: &cancellables)
        $color3.sink { self.defaults.set($0.toHex(), forKey: "color3") }.store(in: &cancellables)
        
        $isAnimationStopped.sink { self.defaults.set($0, forKey: "isAnimationStopped") }.store(in: &cancellables)
        $thickness.sink { self.defaults.set($0, forKey: "thickness") }.store(in: &cancellables)
        $blurRadius.sink { self.defaults.set($0, forKey: "blurRadius") }.store(in: &cancellables)
        $cornerRadius.sink { self.defaults.set($0, forKey: "cornerRadius") }.store(in: &cancellables)
        $pattern.sink { self.defaults.set($0.rawValue, forKey: "pattern") }.store(in: &cancellables)
        $isEnabled.sink { self.defaults.set($0, forKey: "isEnabled") }.store(in: &cancellables)
        $particleOrigin.sink { self.defaults.set($0, forKey: "particleOrigin") }.store(in: &cancellables)
        $useRoundedTop.sink { self.defaults.set($0, forKey: "useRoundedTop") }.store(in: &cancellables)
        $useRoundedBottom.sink { self.defaults.set($0, forKey: "useRoundedBottom") }.store(in: &cancellables)
        $useNotch.sink { self.defaults.set($0, forKey: "useNotch") }.store(in: &cancellables)
        $notchWidth.sink { self.defaults.set($0, forKey: "notchWidth") }.store(in: &cancellables)
        $notchHeight.sink { self.defaults.set($0, forKey: "notchHeight") }.store(in: &cancellables)
        
        $isGlowEnabled.sink { self.defaults.set($0, forKey: "isGlowEnabled") }.store(in: &cancellables)
        $glowWidth.sink { self.defaults.set($0, forKey: "glowWidth") }.store(in: &cancellables)
        
        $animationSpeed.sink { self.defaults.set($0, forKey: "animationSpeed") }.store(in: &cancellables)
        $direction.sink { self.defaults.set($0.rawValue, forKey: "direction") }.store(in: &cancellables)
        $spread.sink { self.defaults.set($0, forKey: "spread") }.store(in: &cancellables)
        $segmentLength.sink { self.defaults.set($0, forKey: "segmentLength") }.store(in: &cancellables)
        $audioReactiveMode.sink { self.defaults.set($0.rawValue, forKey: "audioReactiveMode") }.store(in: &cancellables)
        $bassReactivity.sink { self.defaults.set($0, forKey: "bassReactivity") }.store(in: &cancellables)
        $midReactivity.sink { self.defaults.set($0, forKey: "midReactivity") }.store(in: &cancellables)
        $highReactivity.sink { self.defaults.set($0, forKey: "highReactivity") }.store(in: &cancellables)
    }
    
    let presets: [ColorPreset] = [
        ColorPreset(colors: [.orange, .red, .yellow]),
        ColorPreset(colors: [.blue, .cyan, .purple]),
        ColorPreset(colors: [.green, .mint, .teal]),
        ColorPreset(colors: [.pink, .purple, .blue]),
        ColorPreset(colors: [.yellow, .green, .mint]),
        ColorPreset(colors: [.red, .purple, .pink]),
        ColorPreset(colors: [.cyan, .blue, .indigo]),
        ColorPreset(colors: [.white, .blue, .cyan]),
        ColorPreset(colors: [.orange, .yellow, .white]),
        ColorPreset(colors: [.purple, .pink, .orange]),
        ColorPreset(colors: [.mint, .teal, .blue]),
        ColorPreset(colors: [.pink, .red, .orange]),
        ColorPreset(colors: [.blue, .indigo, .purple]),
        ColorPreset(colors: [.yellow, .orange, .red])
    ]
}
