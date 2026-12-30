import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: VisualizerState
    @State private var selectedTab: SettingsTab? = .appearance
    
    enum SettingsTab: String, CaseIterable, Identifiable {
        case stage = "Light Show"
        case appearance = "Appearance"
        case animation = "Animation Style"
        case audio = "Audio Reactivity"
        case geometry = "Geometry & Particles"
        case presets = "Presets"
        
        var id: String { self.rawValue }
        var icon: String {
            switch self {
            case .stage: return "light.beacon.max.fill"
            case .appearance: return "paintbrush.fill"
            case .animation: return "waveform.path"
            case .audio: return "speaker.wave.3.fill"
            case .geometry: return "skew"
            case .presets: return "circle.grid.3x3.fill"
            }
        }
    }
    
    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    if let imagePath = Bundle.main.path(forResource: "logo", ofType: "png"),
                       let nsImage = NSImage(contentsOfFile: imagePath) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 40, height: 40)
                            .cornerRadius(8)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 24))
                            .foregroundStyle(.purple.gradient)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lumina Edge")
                            .font(.headline)
                        Text("Edge Visualizer")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 10)

                List(SettingsTab.allCases, selection: $selectedTab) { tab in
                    NavigationLink(value: tab) {
                        Label(tab.rawValue, systemImage: tab.icon)
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Settings")
            
            VStack(spacing: 0) {
                Spacer()
                Divider()
                HStack {
                    Button(action: { NSApplication.shared.terminate(nil) }) {
                        Label("Quit", systemImage: "power")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                    Spacer()
                    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                        Text("v\(version)").font(.caption2).foregroundStyle(.tertiary)
                    }
                }
                .padding(12)
            }
        } detail: {
            if let tab = selectedTab {
                DetailView(state: state, tab: tab)
                    .navigationTitle(tab.rawValue)
            } else {
                Text("Select an item").foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 700, minHeight: 500)
    }
}

struct DetailView: View {
    @ObservedObject var state: VisualizerState
    let tab: SettingsView.SettingsTab
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                switch tab {
                case .stage: StageControls(state: state)
                case .appearance: appearanceSection
                case .animation: animationSection
                case .audio: audioSection
                case .geometry: geometrySection
                case .presets: presetsSection
                }
            }
            .padding(.horizontal, 40)
            .padding(.top, 48)
            .padding(.bottom, 32)
            .frame(maxWidth: 650, alignment: .leading)
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Colors")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    HStack(spacing: 16) {
                        ColorPicker("Color 1", selection: $state.color1)
                        ColorPicker("Color 2", selection: $state.color2)
                        ColorPicker("Color 3", selection: $state.color3)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Brightness & Size")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(spacing: 16) {
                        SliderRow(title: "Thickness", value: $state.thickness, range: 1...10, unit: "px")
                        SliderRow(title: "Diffusion", value: $state.blurRadius, range: 0...30, unit: "px")
                    }
                    .padding(8)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Edge Glow")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle("Enable Ambient Glow", isOn: $state.isGlowEnabled)
                        
                        if state.isGlowEnabled {
                            Divider().padding(.vertical, 4)
                            SliderRow(title: "Glow Depth", value: $state.glowWidth, range: 10...150, unit: "pt")
                        }
                    }
                    .padding(12)
                }
            }
        }
    }
    
    private var animationSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pattern Selection")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    Picker("Animation", selection: $state.pattern) {
                        ForEach(AnimationPattern.allCases) { pattern in
                            Text(pattern.rawValue).tag(pattern)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity)
                    .padding(4)
                }
            }
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Dynamics")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(spacing: 16) {
                        Toggle("Stop Animation", isOn: $state.isAnimationStopped)
                        Divider().padding(.vertical, 4)
                        SliderRow(title: "Speed", value: $state.animationSpeed, range: 0.3...3.0, unit: "x")
                        SliderRow(title: "Spread", value: $state.spread, range: 0.2...1.5, unit: "")
                        SliderRow(title: "Segment Length", value: $state.segmentLength, range: 0.2...1.5, unit: "")
                        
                        Divider().padding(.vertical, 4)
                        
                        HStack {
                            Text("Direction")
                                .font(.subheadline)
                            Spacer()
                            Picker("", selection: $state.direction) {
                                ForEach(AnimationDirection.allCases) { dir in
                                    Text(dir.rawValue).tag(dir)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                            .frame(width: 150)
                        }
                    }
                    .padding(8)
                }
            }
        }
    }
    
    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Reactivity Mode")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker("", selection: $state.audioReactiveMode) {
                            ForEach(AudioReactiveMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        
                        Text(modeDescription)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                    .padding(8)
                }
            }
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Frequency Response")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(spacing: 16) {
                        SliderRow(title: "Bass Sensitivity", value: $state.bassReactivity, range: 0...2.0, unit: "")
                        SliderRow(title: "Mid Sensitivity", value: $state.midReactivity, range: 0...2.0, unit: "")
                        SliderRow(title: "High Sensitivity", value: $state.highReactivity, range: 0...2.0, unit: "")
                        
                        Divider().padding(.vertical, 4)
                        
                        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !state.active)) { _ in
                            HStack(spacing: 20) {
                                LevelBar(label: "Bass", level: CGFloat(state.bassLevel), color: state.color1)
                                LevelBar(label: "Mid", level: CGFloat(state.midLevel), color: state.color2)
                                LevelBar(label: "High", level: CGFloat(state.highLevel), color: state.color3)
                            }
                        }
                        .padding(.top, 8)
                    }
                    .padding(12)
                }
            }
        }
    }
    
    private var modeDescription: String {
        switch state.audioReactiveMode {
        case .alwaysOn: return "Animations flow continuously, reacting when music is played."
        // case .onlyWithAudio: return "Visualizer only appears when audio is detected."
        case .disabled: return "Purely manual controls, no audio reactivity."
        }
    }
    
    private var geometrySection: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Screen Features")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle("Top Rounded Corners", isOn: $state.useRoundedTop)
                        Toggle("Bottom Rounded Corners", isOn: $state.useRoundedBottom)
                        Toggle("Camera Notch Tracing", isOn: $state.useNotch)
                        
                        if state.useNotch {
                            Divider().padding(.vertical, 4)
                            VStack(spacing: 12) {
                                SliderRow(title: "Notch Width", value: $state.notchWidth, range: 100...400, unit: "pt")
                                SliderRow(title: "Notch Height", value: $state.notchHeight, range: 10...60, unit: "pt")
                            }
                        }
                    }
                    .padding(12)
                }
            }
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Layout")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                
                GroupBox {
                    VStack(spacing: 16) {
                        SliderRow(title: "Corner Radius", value: $state.cornerRadius, range: 0...100, unit: "pt", onReset: {
                            withAnimation { state.cornerRadius = 24.0 }
                        })
                        SliderRow(title: "Particle Start Point", value: $state.particleOrigin, range: 0...1, unit: "%")
                    }
                    .padding(12)
                }
            }
        }
    }
    
    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Curated Color Schemes")
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)
                .padding(.leading, 4)
            
            GroupBox {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 16) {
                    ForEach(state.presets) { preset in
                        PresetButton(preset: preset, state: state)
                    }
                }
                .padding(16)
            }
        }
    }
}


struct PresetButton: View {
    let preset: ColorPreset
    @ObservedObject var state: VisualizerState
    
    var body: some View {
        Button(action: {
            withAnimation(.spring()) {
                state.color1 = preset.colors[0]
                state.color2 = preset.colors[1]
                state.color3 = preset.colors[2]
            }
        }) {
            Circle()
                .fill(LinearGradient(colors: preset.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 44, height: 44)
                .shadow(radius: 2)
                .overlay(Circle().stroke(.white.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct LevelBar: View {
    let label: String
    let level: CGFloat
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.gray.opacity(0.15))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color.gradient)
                        .frame(height: geo.size.height * min(1.0, level))
                }
            }
            .frame(height: 60)
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
                .uppercaseStyled()
        }
    }
}


extension Text {
    func uppercaseStyled() -> some View {
        self.tracking(1).font(.system(size: 8, weight: .bold))
    }
}


