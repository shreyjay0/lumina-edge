import Cocoa
import QuartzCore

class EdgeWindow: NSWindow {
    init() {
        let screenRect = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        super.init(
            contentRect: screenRect,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .statusBar
        self.ignoresMouseEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        self.hasShadow = false
        
        setupEdgeLayers()
    }
    
    private func setupEdgeLayers() {
        guard let contentView = self.contentView else { return }
        contentView.wantsLayer = true
        let rootLayer = contentView.layer!
        
        let borderLayer = CAGradientLayer()
        borderLayer.frame = rootLayer.bounds
        borderLayer.colors = [NSColor.systemPink.cgColor, NSColor.systemPurple.cgColor]
        borderLayer.startPoint = CGPoint(x: 0, y: 0)
        borderLayer.endPoint = CGPoint(x: 1, y: 1)
        
        let thickness: CGFloat = 8.0
        let mask = CAShapeLayer()
        let path = CGMutablePath()
        path.addRect(rootLayer.bounds)
        path.addRect(rootLayer.bounds.insetBy(dx: thickness, dy: thickness))
        mask.path = path
        mask.fillRule = .evenOdd
        borderLayer.mask = mask
        
        borderLayer.shadowColor = NSColor.systemPink.cgColor
        borderLayer.shadowRadius = 15
        borderLayer.shadowOpacity = 0.8
        borderLayer.shadowOffset = .zero
        
        rootLayer.addSublayer(borderLayer)
        
        let anim = CABasicAnimation(keyPath: "opacity")
        anim.fromValue = 0.3
        anim.toValue = 1.0
        anim.duration = 1.0
        anim.autoreverses = true
        anim.repeatCount = .infinity
        borderLayer.add(anim, forKey: "pulse")
    }
}

let app = NSApplication.shared
let window = EdgeWindow()
window.makeKeyAndOrderFront(nil)
print("✨ Edge Window Prototype active. You should see a pulsing border around the screen.")
print("Press Ctrl+C to exit.")
app.run()
