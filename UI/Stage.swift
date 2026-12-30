import SwiftUI

struct StageControls: View {
    @ObservedObject var state: VisualizerState
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Light show").font(.title.bold())
            Picker("Mode", selection: $state.scene.mode) {
                ForEach(StageMode.allCases, id: \.self) { Text($0.rawValue) }
            }.pickerStyle(.segmented)
            HStack {
                Button("Start show") {
                    state.beginSession(state.scene.mode)
                }.buttonStyle(.borderedProminent)
                Button("Return to edges") { state.playing = nil }
                Spacer()
                TimelineView(.animation(minimumInterval: 0.25, paused: !state.active)) { _ in
                    Text(state.active ? "\(Int(state.rhythm.bpm)) BPM" : state.captureStatus)
                }
            }
            Text("DJ and Smart Auto cover the selected display. Press Esc to return to Edges.")
            Picker("Display", selection: $state.output) {
                Text("Primary").tag("main")
                Text("All displays").tag("all")
                ForEach(NSScreen.screens, id: \.stageID) { screen in
                    Text(screen.localizedName).tag(screen.stageID)
                }
            }
            Picker("Show palette", selection: $state.scene.palette) {
                ForEach(ScenePreset.palettes, id: \.self) { Text($0) }
            }
            Slider(value: $state.scene.intensity, in: 0...1) { Text("Intensity") }
            Slider(value: $state.scene.sensitivity, in: ScenePreset.sensitivityRange, step: ScenePreset.sensitivityStep) { Text("Sensitivity") }
            Divider()
            SyncControl(state: state)
            Toggle("Save power during quiet passages", isOn: $state.batteryAware)
            Text("On battery or in Low Power Mode, quiet visuals run at up to 24 fps.")
                .font(.caption).foregroundStyle(.secondary)
            Slider(value: $state.limit, in: 0.1...1) { Text("Show brightness ceiling") }
            Toggle("Reduce motion", isOn: $state.reduced)
            Toggle("Enable flashes for this session", isOn: $state.flashes)
                .disabled(state.reduced || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
            Text("Flashing lights may trigger seizures. Leave flashes off if sensitive.").foregroundStyle(.secondary)
            Text("1–9 saved shows  ·  ← → palette   ↑ ↓ intensity   − + sensitivity   Space burst   B blackout   Esc exit").font(.caption)
            Divider()
            Text("Saved shows").font(.headline)
            HStack {
                TextField("Scene name", text: $name)
                Button("Save") {
                    var copy = state.scene
                    copy.id = UUID()
                    copy.name = name
                    state.shows.append(copy)
                    name = ""
                }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            ForEach(state.shows) { show in
                HStack {
                    Button(show.name) {
                        state.scene = show
                        state.beginSession(show.mode)
                    }
                    Text(show.mode.rawValue + " · " + show.palette).foregroundStyle(.secondary)
                    Spacer()
                    Button("Delete") { state.shows.removeAll { $0.id == show.id } }
                }
            }
        }
    }
}

extension NSScreen {
    var stageID: String {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? localizedName
    }
}

class StageWindow: NSWindow {
    var controls: VisualizerState?
    override var canBecomeKey: Bool { controls != nil }
    override func cancelOperation(_ sender: Any?) { controls?.playing = nil }

    // Catch show controls before the hosting view can use Space to press a button.
    override func sendEvent(_ event: NSEvent) {
        guard event.type == .keyDown, event.modifierFlags.intersection([.command, .option, .control]).isEmpty
        else { return super.sendEvent(event) }
        guard let state = controls else { return super.sendEvent(event) }
        switch event.charactersIgnoringModifiers {
        case "-", "_": state.scene.adjustSensitivity(by: -1); return
        case "+", "=": state.scene.adjustSensitivity(by: 1); return
        case "0": state.scene.sensitivity = 1; return
        default: break
        }
        if let key = event.charactersIgnoringModifiers, let number = Int(key),
           (1...9).contains(number), number <= state.shows.count {
            state.scene = state.shows[number - 1]
            state.beginSession(state.scene.mode)
            return
        }
        switch event.keyCode {
        case 53: state.playing = nil
        case 49: state.rhythm.burst(Date.timeIntervalSinceReferenceDate, flashes: state.flashes)
        case 11: if !event.isARepeat { state.blackout.toggle() }
        case 125, 126:
            state.scene.intensity = min(1, max(0, state.scene.intensity + (event.keyCode == 126 ? 0.05 : -0.05)))
        case 123, 124:
            let options = ScenePreset.palettes
            let index = options.firstIndex(of: state.scene.palette) ?? 0
            state.scene.palette = options[(index + options.count + (event.keyCode == 124 ? 1 : -1)) % options.count]
        default: super.sendEvent(event)
        }
    }
}

private struct SyncControl: View {
    @ObservedObject var state: VisualizerState
    var editing: (Bool) -> Void = { _ in }

    var body: some View {
        HStack {
            Slider(value: $state.visualDelay, in: 0...500, step: 5, onEditingChanged: editing) {
                Text("Light delay")
            }
            Text("\(Int(state.visualDelay)) ms").monospacedDigit().frame(width: 58, alignment: .trailing)
            Button("Reset") { state.visualDelay = 0 }.controlSize(.small)
        }.help("If Bluetooth audio arrives after the lights, increase the delay. Applies to all modes.")
    }
}

private struct LiveSensitivity: View {
    @ObservedObject var state: VisualizerState
    @State private var hovering = false
    @State private var dragging = false
    @State private var recent = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let visible = hovering || dragging || recent
        VStack(spacing: 8) {
            HStack {
                Label("Sensitivity", systemImage: "waveform")
                Spacer()
                Text(String(format: "%.2f×", state.scene.sensitivity)).monospacedDigit()
                Button("Reset") { state.scene.sensitivity = 1 }
                    .controlSize(.small).help("Reset to 1.00× (0)")
            }
            HStack {
                Button { state.scene.adjustSensitivity(by: -1) } label: {
                    Image(systemName: "minus")
                }.accessibilityLabel("Decrease sensitivity")
                Slider(value: $state.scene.sensitivity, in: ScenePreset.sensitivityRange,
                       step: ScenePreset.sensitivityStep, onEditingChanged: { dragging = $0 })
                    .accessibilityLabel("Live music sensitivity")
                Button { state.scene.adjustSensitivity(by: 1) } label: {
                    Image(systemName: "plus")
                }.accessibilityLabel("Increase sensitivity")
            }.buttonStyle(.plain)
            SyncControl(state: state) { dragging = $0 }
        }
        .padding(16)
        .frame(width: 340)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .preferredColorScheme(.dark)
        .opacity(visible ? 1 : 0)
        .animation(reduceMotion || state.reduced ? nil : .easeOut(duration: 0.18), value: visible)
        .padding(.bottom, 32)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .task(id: state.scene.sensitivity) {
            recent = true
            do { try await Task.sleep(nanoseconds: 2_500_000_000) }
            catch { return }
            recent = false
        }
    }
}

struct StageView: View {
    @ObservedObject var state: VisualizerState
    @Environment(\.accessibilityReduceMotion) private var systemReduced
    @State private var hovering = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if state.immersive { Color.black }
            if state.active && !state.blackout {
                TimelineView(.animation(minimumInterval: state.immersive && !state.conserving ? 1.0 / 60 : 1.0 / 24)) { frame in
                    let now = frame.date.timeIntervalSinceReferenceDate
                    Canvas { context, size in
                        draw(&context, size, now)
                    }
                    .compositingGroup()
                    .opacity(state.limit * state.scene.intensity * state.rhythm.visibility(now))
                }
            }
            if state.immersive {
                if !state.active && !state.blackout {
                    VStack(spacing: 16) {
                        Text(state.captureStatus).font(.title3).multilineTextAlignment(.center)
                        Text("Allow System Audio Recording Only in Privacy & Security, then play music in another app.")
                            .foregroundStyle(.secondary)
                        HStack {
                            Button("Retry Audio Capture") { state.retryCapture() }
                            Button("Open Privacy Settings") {
                                state.playing = nil
                                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            Button("Exit (Esc)") { state.playing = nil }
                        }
                    }
                    .preferredColorScheme(.dark)
                    .padding(32).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Button("Exit  ⎋") { state.playing = nil }
                    .padding(32).opacity(hovering ? 1 : 0.01)
                    .onHover { hovering = $0 }
            }
        }
        .overlay(alignment: .bottom) {
            if state.immersive && !state.blackout {
                LiveSensitivity(state: state)
            }
        }
        .ignoresSafeArea()
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ now: Double) {
        let music = state.rhythm
        let calm = systemReduced || state.reduced
        ctx.blendMode = .plusLighter
        let show = LightShow(music: music, now: now, palette: state.scene.palette,
                             automatic: state.playing == .auto, reduced: calm, flashes: state.flashes && state.immersive,
                             treble: Double(state.frequencyData.suffix(12).max() ?? 0), ambient: !state.immersive)
        ctx.scaleBy(x: size.width / 1600, y: size.height / 1000)
        var ramp: GraphicsContext.Shading?
        show.render { mark in
            var layer = ctx
            layer.opacity = min(1, mark.alpha)
            if mark.height > 0 {
                let center = mark.points[0]
                let color = Color(hex: mark.colors[0]) ?? .white
                layer.translateBy(x: center.x, y: center.y)
                layer.scaleBy(x: mark.width, y: mark.height)
                layer.fill(Path(CGRect(x: -1, y: -1, width: 2, height: 2)),
                           with: .radialGradient(Gradient(colors: [color, color.opacity(0)]),
                                                 center: .zero, startRadius: 0, endRadius: 1))
            } else {
                var path = Path()
                path.addLines(mark.points)
                if ramp == nil {
                    let colors = mark.colors.compactMap { Color(hex: $0) }
                    ramp = .linearGradient(Gradient(colors: colors), startPoint: .zero,
                                           endPoint: CGPoint(x: 1600, y: 0))
                }
                if let ramp = ramp { layer.stroke(path, with: ramp, lineWidth: mark.width) }
            }
        }
    }
}
