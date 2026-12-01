import AppKit
import WebKit
import QuartzCore

enum AgentPointerMode: String, CaseIterable {
    case arrow, hand, grab

    init(css: String?) {
        switch css {
        case "pointer": self = .hand
        case "grab", "grabbing": self = .grab
        default: self = .arrow
        }
    }

    var path: CGPath {
        switch self {
        case .arrow: return FinrowCursorPaths.arrow
        case .hand: return FinrowCursorPaths.hand
        case .grab: return FinrowCursorPaths.grab
        }
    }

    var hotspot: CGPoint {
        switch self {
        case .arrow: return CGPoint(x: 3.414, y: 3.414)
        case .hand: return CGPoint(x: 12.2, y: 9.3)
        case .grab: return CGPoint(x: 16, y: 17)
        }
    }

    var scale: CGFloat { self == .arrow ? 1.1 : 1.15 }
}

/// Native presentation only: no global mouse moves, additional windows,
/// DOM injection, or input privileges.
@MainActor
final class AgentCursor {
    static let shared = AgentCursor()
    private weak var stage: StageView?

    func show(_ web: WKWebView, at css: [Double], mode: AgentPointerMode, clicked: Bool = false) {
        guard let next = web.superview as? StageView,
              let point = PageHands.localPoint(web, at: css) else { hide(); return }
        if stage !== next { hide() }
        if next.presentAgentCursor(on: web, at: point, mode: mode, clicked: clicked) {
            stage = next
        } else { hide() }
    }

    func hide() {
        stage?.clearAgentCursor()
        stage = nil
    }
}

/// Sibling of the visible WebKit view, clipped to its viewport. Never
/// accepts hits or becomes first responder.
final class AgentCursorOverlay: NSView {
    private(set) weak var web: WKWebView?
    private let glyph = AgentCursorGlyph(frame: NSRect(x: 0, y: 0, width: 64, height: 64))
    private let tap = NSView(frame: NSRect(x: 0, y: 0, width: 8, height: 8))
    private var placed = false
    private var expiry: DispatchWorkItem?
    private var generation = 0
    override var isFlipped: Bool { true }

    init(web: WKWebView) {
        self.web = web
        super.init(frame: web.frame)
        wantsLayer = true
        layer?.masksToBounds = true
        setAccessibilityElement(false)
        tap.wantsLayer = true
        tap.layer?.cornerRadius = 4
        tap.layer?.opacity = 0
        tap.layer?.backgroundColor = NSColor(srgbRed: 37.0 / 255, green: 99.0 / 255, blue: 235.0 / 255, alpha: 1).cgColor
        tap.layer?.shadowColor = tap.layer?.backgroundColor
        tap.layer?.shadowOpacity = 0.6
        tap.layer?.shadowRadius = 5
        tap.layer?.shadowOffset = .zero
        addSubview(tap)
        glyph.wantsLayer = true
        addSubview(glyph)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func reveal(at local: NSPoint, mode: AgentPointerMode, clicked: Bool, expired: @escaping () -> Void) {
        glyph.mode = mode
        let origin = NSPoint(x: local.x - 14, y: local.y - 14)
        let distance = hypot(origin.x - glyph.frame.minX, origin.y - glyph.frame.minY)
        if placed, !Motion.reduced, distance > 1 {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = min(0.18, max(0.08, Double(distance) / 1800))
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1, 0.3, 1)
                glyph.animator().setFrameOrigin(origin)
            }
        } else {
            glyph.layer?.removeAllAnimations()
            glyph.setFrameOrigin(origin)
        }
        placed = true

        // Exact click location, not a ring moving with the cursor.
        if clicked {
            tap.setFrameOrigin(NSPoint(x: local.x - 4, y: local.y - 4))
            tap.layer?.removeAllAnimations()
            if !Motion.reduced {
                let fade = CABasicAnimation(keyPath: "opacity")
                fade.fromValue = 0.8
                fade.toValue = 0
                fade.duration = 0.22
                tap.layer?.add(fade, forKey: "agent-click")
            }
        }
        expiry?.cancel()
        generation += 1
        let current = generation
        let job = DispatchWorkItem { [weak self] in
            guard let self, self.generation == current, self.superview != nil else { return }
            expired()
        }
        expiry = job
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: job)
    }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        if superview == nil {
            generation += 1
            expiry?.cancel()
            expiry = nil
            glyph.layer?.removeAllAnimations()
            tap.layer?.removeAllAnimations()
        }
    }
}

/// Finrow's original path geometry, drawn at the backing scale.
final class AgentCursorGlyph: NSView {
    var mode = AgentPointerMode.arrow { didSet { if oldValue != mode { needsDisplay = true } } }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
            NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a).cgColor
        }
        let blue = dark ? color(96, 165, 250) : color(37, 99, 235)
        let body = dark ? color(10, 10, 10) : color(255, 255, 255)
        let scale = mode.scale, hotspot = mode.hotspot
        ctx.saveGState()
        ctx.translateBy(x: 14 - hotspot.x * scale, y: 14 - hotspot.y * scale)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.setLineWidth(1.5)
        ctx.setShadow(offset: CGSize(width: 0, height: 2), blur: 4, color: color(0, 0, 0, 0.34))
        ctx.addPath(mode.path)
        ctx.setFillColor(body)
        ctx.setStrokeColor(blue)
        ctx.drawPath(using: .fillStroke)
        ctx.setShadow(offset: .zero, blur: 3, color: color(37, 99, 235, 0.42))
        ctx.addPath(mode.path)
        ctx.strokePath()
        ctx.setShadow(offset: .zero, blur: 0, color: nil)
        if mode != .arrow {
            ctx.setLineWidth(0.75)
            ctx.addPath(FinrowCursorPaths.fingers)
            ctx.strokePath()
        }
        ctx.restoreGState()

        // A small blue globe bead beyond the cursor's body.
        let ball = CGRect(x: 30, y: 29, width: 17, height: 17)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 6, color: color(37, 99, 235, 0.48))
        ctx.setFillColor(color(37, 99, 235))
        ctx.fillEllipse(in: ball)
        ctx.setShadow(offset: .zero, blur: 0, color: nil)
        ctx.saveGState()
        ctx.addEllipse(in: ball)
        ctx.clip()
        if let space = CGColorSpace(name: CGColorSpace.sRGB),
           let gradient = CGGradient(colorsSpace: space, colors: [color(96, 165, 250), color(29, 78, 216)] as CFArray, locations: [0, 1]) {
            ctx.drawLinearGradient(gradient, start: CGPoint(x: ball.midX, y: ball.minY),
                                   end: CGPoint(x: ball.midX, y: ball.maxY), options: [])
        }
        ctx.restoreGState()
        ctx.setStrokeColor(color(147, 197, 253))
        ctx.setLineWidth(0.8)
        ctx.strokeEllipse(in: ball.insetBy(dx: 0.4, dy: 0.4))
        ctx.translateBy(x: ball.minX + 3, y: ball.minY + 3)
        ctx.scaleBy(x: 11.0 / 16, y: 11.0 / 16)
        ctx.setFillColor(color(255, 255, 255))
        ctx.addPath(FinrowCursorPaths.globe)
        ctx.drawPath(using: .eoFill)
        ctx.restoreGState()
    }
}
