import Cocoa
import SwiftUI
import Combine

class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    
    var overlays: [StageWindow] = []
    var settingsWindow: NSWindow?
    let state = VisualizerState()
    var analyzer: AudioAnalyzer?
    var statusItem: NSStatusItem?
    
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        
        setupStatusItem()
        state.$playing.removeDuplicates().combineLatest(state.$output)
            .receive(on: DispatchQueue.main).sink { [weak self] _ in self?.setupOverlay() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in self?.setupOverlay() }.store(in: &cancellables)
        
        analyzer = AudioAnalyzer(state: state)
        state.beginSession = { [weak self] mode in self?.analyzer?.beginSession(mode) }
        analyzer?.onSessionFailure = { [weak self] reason in self?.showCaptureHelp(reason) }
        state.retryCapture = { [weak self] in self?.analyzer?.start() }
        analyzer?.start()
        state.$playing.removeDuplicates().receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        
        state.$pattern.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        state.$animationSpeed.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        state.$thickness.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        state.$audioReactiveMode.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        state.$isGlowEnabled.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        state.$useNotch.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
        state.$isAnimationStopped.sink { [weak self] _ in self?.setupMenu() }.store(in: &cancellables)
    }
    
    var cancellables = Set<AnyCancellable>()
    
    func applicationWillTerminate(_ notification: Notification) { analyzer?.stop() }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if sender == settingsWindow {
            settingsWindow?.orderOut(nil)
            return false
        }
        return true
    }
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "Lumina Edge")
        }
        
        setupMenu()
    }
    
    @objc private func toggleSession() {
        if state.running { state.playing = nil }
        else { state.beginSession(state.scene.mode) }
    }

    private func showCaptureHelp(_ reason: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Lumina Edge couldn’t start system audio"
        alert.informativeText = """
        \(reason)

        Allow Lumina Edge under Privacy & Security → Screen & System Audio Recording → System Audio Recording Only, then reopen this copy.

        \(Bundle.main.bundlePath)
        """
        alert.addButton(withTitle: "Show App and Privacy Settings")
        alert.addButton(withTitle: "Retry Session")
        alert.addButton(withTitle: "Cancel")
        switch alert.runModal() {
        case .alertFirstButtonReturn:
            NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                NSWorkspace.shared.open(url)
            }
        case .alertSecondButtonReturn: state.beginSession(state.scene.mode)
        default: break
        }
    }

    @objc private func retryAudio() { state.retryCapture() }

    private func setupMenu() {
        let menu = NSMenu()
        let session = NSMenuItem(title: state.running ? "End Session" : "Start Session",
                                 action: #selector(toggleSession), keyEquivalent: "")
        session.target = self
        menu.addItem(session)
        let retry = NSMenuItem(title: "Retry Audio Capture", action: #selector(retryAudio), keyEquivalent: "")
        retry.target = self
        menu.addItem(retry)
        
        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(showSettingsMenu), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        
        let patternSubmenu = NSMenu()
        for pattern in AnimationPattern.allCases {
            let item = NSMenuItem(title: pattern.rawValue, action: #selector(selectPattern(_:)), keyEquivalent: "")
            item.representedObject = pattern
            item.state = (state.pattern == pattern) ? .on : .off
            patternSubmenu.addItem(item)
        }
        let patternItem = NSMenuItem(title: "Patterns", action: nil, keyEquivalent: "")
        patternItem.submenu = patternSubmenu
        menu.addItem(patternItem)
        
        let presetSubmenu = NSMenu()
        for (index, preset) in state.presets.enumerated() {
            let item = NSMenuItem(title: "Preset \(index + 1)", action: #selector(selectPreset(_:)), keyEquivalent: "")
            item.representedObject = preset
            item.image = createSwatch(for: preset)
            presetSubmenu.addItem(item)
        }
        let presetItem = NSMenuItem(title: "Presets", action: nil, keyEquivalent: "")
        presetItem.submenu = presetSubmenu
        menu.addItem(presetItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let speedSubmenu = NSMenu()
        let speeds: [(String, CGFloat)] = [("Slow", 0.5), ("Normal", 1.0), ("Fast", 2.0), ("Turbo", 4.0)]
        for (label, value) in speeds {
            let item = NSMenuItem(title: label, action: #selector(selectSpeed(_:)), keyEquivalent: "")
            item.representedObject = value
            item.state = (abs(state.animationSpeed - value) < 0.1) ? .on : .off
            speedSubmenu.addItem(item)
        }
        let speedItem = NSMenuItem(title: "Animation Speed", action: nil, keyEquivalent: "")
        speedItem.submenu = speedSubmenu
        menu.addItem(speedItem)
        
        let thicknessSubmenu = NSMenu()
        let thicknesses: [(String, CGFloat)] = [("Fine", 0.5), ("Thin", 1.0), ("Medium", 2.0), ("Thick", 4.0), ("Ultra", 8.0)]
        for (label, value) in thicknesses {
            let item = NSMenuItem(title: label, action: #selector(selectThickness(_:)), keyEquivalent: "")
            item.representedObject = value
            item.state = (abs(state.thickness - value) < 0.1) ? .on : .off
            thicknessSubmenu.addItem(item)
        }
        let thicknessItem = NSMenuItem(title: "Line Thickness", action: nil, keyEquivalent: "")
        thicknessItem.submenu = thicknessSubmenu
        menu.addItem(thicknessItem)
        
        let audioModeSubmenu = NSMenu()
        for mode in AudioReactiveMode.allCases {
            let item = NSMenuItem(title: mode.rawValue, action: #selector(selectAudioMode(_:)), keyEquivalent: "")
            item.representedObject = mode
            item.state = (state.audioReactiveMode == mode) ? .on : .off
            audioModeSubmenu.addItem(item)
        }
        let audioModeItem = NSMenuItem(title: "Audio Mode", action: nil, keyEquivalent: "")
        audioModeItem.submenu = audioModeSubmenu
        menu.addItem(audioModeItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let glowItem = NSMenuItem(title: "Enable Glow", action: #selector(toggleGlow), keyEquivalent: "g")
        glowItem.state = state.isGlowEnabled ? .on : .off
        menu.addItem(glowItem)
        
        let notchItem = NSMenuItem(title: "Trace Notch", action: #selector(toggleNotch), keyEquivalent: "n")
        notchItem.state = state.useNotch ? .on : .off
        menu.addItem(notchItem)
        
        let stopItem = NSMenuItem(title: "Stop Animation", action: #selector(toggleStop), keyEquivalent: "s")
        stopItem.state = state.isAnimationStopped ? .on : .off
        menu.addItem(stopItem)
        
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Lumina Edge", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        
        statusItem?.menu = menu
    }
    
    private func createSwatch(for preset: ColorPreset) -> NSImage {
        let size = NSSize(width: 16, height: 16)
        let image = NSImage(size: size)
        image.lockFocus()
        
        let context = NSGraphicsContext.current?.cgContext
        let colors = preset.colors.map { NSColor($0).cgColor }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: [0.0, 0.5, 1.0])
        
        let path = CGPath(roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 4, cornerHeight: 4, transform: nil)
        context?.addPath(path)
        context?.clip()
        
        if let gradient = gradient {
            context?.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        }
        
        image.unlockFocus()
        return image
    }
    
    @objc func selectPattern(_ sender: NSMenuItem) {
        if let pattern = sender.representedObject as? AnimationPattern {
            state.pattern = pattern
            setupMenu()
        }
    }
    
    @objc func selectPreset(_ sender: NSMenuItem) {
        if let preset = sender.representedObject as? ColorPreset {
            state.color1 = preset.colors[0]
            state.color2 = preset.colors[1]
            state.color3 = preset.colors[2]
        }
    }
    
    @objc func selectSpeed(_ sender: NSMenuItem) {
        if let speed = sender.representedObject as? CGFloat {
            state.animationSpeed = speed
            setupMenu()
        }
    }
    
    @objc func selectThickness(_ sender: NSMenuItem) {
        if let thickness = sender.representedObject as? CGFloat {
            state.thickness = thickness
            setupMenu()
        }
    }
    
    @objc func selectAudioMode(_ sender: NSMenuItem) {
        if let mode = sender.representedObject as? AudioReactiveMode {
            state.audioReactiveMode = mode
            setupMenu()
        }
    }
    
    @objc func toggleGlow() {
        state.isGlowEnabled.toggle()
        setupMenu()
    }
    
    @objc func toggleNotch() {
        state.useNotch.toggle()
        setupMenu()
    }
    
    @objc func toggleStop() {
        state.isAnimationStopped.toggle()
        setupMenu()
    }
    
    @objc func showSettingsMenu() {
        showSettings()
    }
    
    
    private func setupOverlay() {
        overlays.forEach { $0.orderOut(nil) }
        overlays.removeAll()
        if !state.immersive { state.blackout = false }
        let screens = NSScreen.screens
        let chosen = screens.filter { state.output == "all" || $0.stageID == state.output }
        for screen in chosen.isEmpty ? Array(screens.prefix(1)) : chosen {
            let window = StageWindow(contentRect: screen.frame, styleMask: .borderless,
                                     backing: .buffered, defer: false)
            window.setFrame(screen.frame, display: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.level = state.immersive ? .popUpMenu : .statusBar
            window.ignoresMouseEvents = !state.immersive
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
            window.hasShadow = false
            window.controls = state.immersive ? state : nil
            window.contentView = NSHostingView(rootView: VisualizerView(state: state))
            window.orderFrontRegardless()
            overlays.append(window)
        }
        if state.immersive {
            settingsWindow?.orderOut(nil)
            NSApp.activate(ignoringOtherApps: true)
            overlays.first?.makeKey()
        }
    }

    func showSettings() {
        if state.immersive { state.playing = nil }
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.center()
            window.title = "Lumina Edge Settings"
            window.contentView = NSHostingView(rootView: SettingsView(state: state))
            window.delegate = self
            window.isReleasedWhenClosed = false
            
            settingsWindow = window
        }
        
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
