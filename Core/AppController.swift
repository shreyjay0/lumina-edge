import Cocoa
import SwiftUI

class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    
    var overlayWindow: NSWindow?
    var settingsWindow: NSWindow?
    let state = VisualizerState()
    var analyzer: AudioAnalyzer?
    var statusItem: NSStatusItem?
    
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        
        setupStatusItem()
        setupOverlay()
        
        analyzer = AudioAnalyzer(state: state)
        analyzer?.start()
    }
    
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
    
    private func setupMenu() {
        let menu = NSMenu()
        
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
        
        let notchItem = NSMenuItem(title: "Trace Notch", action: #selector(toggleNotch), keyEquivalent: "n")
        notchItem.state = state.useNotch ? .on : .off
        menu.addItem(notchItem)
        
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
    
    @objc func toggleNotch() {
        state.useNotch.toggle()
        setupMenu()
    }
    
    @objc func showSettingsMenu() {
        showSettings()
    }
    
    
    private func setupOverlay() {
        let screenRect = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let window = NSWindow(
            contentRect: screenRect,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .statusBar 
        window.ignoresMouseEvents = true 
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.hasShadow = false
        
        let visualizerView = VisualizerView(state: state)
        let hostingView = NSHostingView(rootView: visualizerView)
        window.contentView = hostingView
        
        window.makeKeyAndOrderFront(nil)
        self.overlayWindow = window
    }
    
    func showSettings() {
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
