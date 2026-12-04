import AppKit
import WebKit
import QuartzCore

enum AgentCursorStyle: String, CaseIterable {
    case finrow, standard, sketch, pixelated, novel, bubblegum, ink, chrome, porcelain

    var title: String {
        switch self {
        case .finrow: return "Luna"
        case .sketch: return "Sketch-based"
        default: return rawValue.capitalized
        }
    }
}

enum AgentCursorGlow: String, CaseIterable {
    case off, soft, bright
    var title: String { rawValue.capitalized }
    var radius: CGFloat { self == .bright ? 7 : (self == .soft ? 4 : 0) }
    var opacity: CGFloat { self == .bright ? 0.65 : (self == .soft ? 0.36 : 0) }
}

enum AgentPointerMode: String, CaseIterable {
    case arrow, hand, grab, grabbing

    var title: String { self == .hand ? "Pointer" : rawValue.capitalized }

    init(css: String?) {
        switch css {
        case "pointer": self = .hand
        case "grab": self = .grab
        case "grabbing": self = .grabbing
        default: self = .arrow
        }
    }

    var path: CGPath {
        switch self {
        case .arrow: return FinrowCursorPaths.arrow
        case .hand: return FinrowCursorPaths.hand
        case .grab, .grabbing: return FinrowCursorPaths.grab
        }
    }

    var hotspot: CGPoint {
        switch self {
        case .arrow: return CGPoint(x: 3.414, y: 3.414)
        case .hand: return CGPoint(x: 12.2, y: 9.3)
        case .grab, .grabbing: return CGPoint(x: 16, y: 17)
        }
    }

    var scale: CGFloat { self == .arrow ? 1.35 : 1.45 }

    func referenceHotspot(style: AgentCursorStyle) -> CGPoint {
        switch self {
        case .arrow: return style == .novel ? CGPoint(x: 7, y: 5) : CGPoint(x: 12, y: 6)
        case .hand: return style == .novel ? CGPoint(x: 17, y: 4) : CGPoint(x: 13, y: 4)
        case .grab, .grabbing: return CGPoint(x: 24, y: 23)
        }
    }
}

/// Native presentation only: no global mouse moves, additional windows,
/// DOM injection, or input privileges.
@MainActor
final class AgentCursor {
    static let shared = AgentCursor()
    private weak var stage: StageView?

    func show(_ web: WKWebView, at css: [Double], mode: AgentPointerMode, clicked: Bool = false) {
        guard Shared.prefs.agentCursorVisible,
              let next = web.superview as? StageView,
              let point = PageHands.localPoint(web, at: css) else { hide(); return }
        if stage !== next { hide() }
        if next.presentAgentCursor(on: web, at: point, mode: mode, clicked: clicked) {
            stage = next
        } else { hide() }
    }

    func updateAppearance(style: AgentCursorStyle, glow: AgentCursorGlow, visible: Bool) {
        if visible { stage?.updateAgentCursorAppearance(style: style, glow: glow) }
        else { hide() }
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
    private let glyph = AgentCursorGlyph(frame: NSRect(x: 0, y: 0, width: AgentCursorGlyph.side, height: AgentCursorGlyph.side))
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

    func configure(style: AgentCursorStyle, glow: AgentCursorGlow) {
        glyph.style = style
        glyph.glow = glow
        tap.layer?.shadowRadius = glow.radius
        tap.layer?.shadowOpacity = Swift.Float(glow.opacity)
    }

    func reveal(at local: NSPoint, mode: AgentPointerMode, clicked: Bool, expired: @escaping () -> Void) {
        configure(style: Shared.prefs.agentCursorStyle, glow: Shared.prefs.agentCursorGlow)
        glyph.mode = mode
        let origin = NSPoint(x: local.x - AgentCursorGlyph.anchor, y: local.y - AgentCursorGlyph.anchor)
        let distance = hypot(origin.x - glyph.frame.minX, origin.y - glyph.frame.minY)
        if placed, !Motion.reduced, distance > 1 {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = min(0.18, max(0.08, Double(distance) / 1800))
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1, 0.36, 1)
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

/// The exact same native renderer for the live cursor and Settings previews.
final class AgentCursorGlyph: NSView {
    static let side: CGFloat = 82
    static let anchor: CGFloat = 25
    var mode = AgentPointerMode.arrow { didSet { if oldValue != mode { needsDisplay = true } } }
    var style = AgentCursorStyle.standard { didSet { if oldValue != style { needsDisplay = true } } }
    var glow = AgentCursorGlow.soft { didSet { if oldValue != glow { needsDisplay = true } } }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    static func color(_ rgb: UInt32, alpha: CGFloat = 1) -> CGColor {
        NSColor(srgbRed: CGFloat((rgb >> 16) & 255) / 255,
                green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: alpha).cgColor
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let blue = Self.color(dark ? 0x60A5FA : 0x2563EB)
        let body: UInt32 = dark ? 0x0A0A0A : 0xFFFFFF
        let reference = CursorReferenceArt.layers(style: style, mode: mode)
        let layers: [CursorReferenceArt.Layer] = style == .finrow
            ? [CursorReferenceArt.Layer(path: mode.path, fill: body, stroke: dark ? 0x60A5FA : 0x2563EB, width: 1.25)]
                + (mode == .arrow ? [] : [CursorReferenceArt.Layer(path: FinrowCursorPaths.fingers, fill: nil, stroke: dark ? 0x60A5FA : 0x2563EB, width: 0.75)])
            : reference
        guard let first = layers.first else { return }
        let scale: CGFloat = style == .standard ? 0.48 : (style == .finrow ? mode.scale : 0.72)
        let hotspot = style == .finrow ? mode.hotspot : mode.referenceHotspot(style: style)
        let origin = CGPoint(x: Self.anchor - hotspot.x * scale, y: Self.anchor - hotspot.y * scale)
        let silhouette = first.path.boundingBoxOfPath

        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setLineJoin(first.pixel ? .miter : .round)
        ctx.setLineCap(.round)
        ctx.setMiterLimit(2)

        // An ambient shadow beneath the silhouette, not a glow ring or
        // animated UI border. Draw the actual art again over both effects.
        ctx.setShadow(offset: CGSize(width: 0, height: 2 / scale), blur: 3 / scale,
                      color: Self.color(0, alpha: dark ? 0.50 : 0.24))
        ctx.setFillColor(first.fill.map { Self.color($0) } ?? Self.color(0xD6E0EC))
        ctx.addPath(first.path)
        ctx.fillPath()
        if glow != .off {
            ctx.setShadow(offset: .zero, blur: glow.radius / scale,
                          color: Self.color(0x2563EB, alpha: glow.opacity))
            ctx.setStrokeColor(blue)
            ctx.setLineWidth(first.width + 0.9 / scale)
            ctx.addPath(first.path)
            ctx.strokePath()
        }
        ctx.setShadow(offset: .zero, blur: 0, color: nil)
        for layer in layers { draw(layer, in: ctx) }
        ctx.restoreGState()

        // The bead follows the silhouette's lower right; never its hotspot.
        let ball = CGRect(x: min(58, max(30, origin.x + silhouette.maxX * scale - 2)),
                          y: min(58, max(29, origin.y + silhouette.maxY * scale - 6)),
                          width: 16, height: 16)
        ctx.saveGState()
        if glow != .off {
            ctx.setShadow(offset: .zero, blur: glow.radius + 1,
                          color: Self.color(0x2563EB, alpha: glow.opacity))
        }
        ctx.setFillColor(Self.color(0x2563EB))
        ctx.fillEllipse(in: ball)
        ctx.setShadow(offset: .zero, blur: 0, color: nil)
        ctx.saveGState()
        ctx.addEllipse(in: ball)
        ctx.clip()
        if let space = CGColorSpace(name: CGColorSpace.sRGB),
           let gradient = CGGradient(colorsSpace: space, colors: [Self.color(0x60A5FA), Self.color(0x1D4ED8)] as CFArray, locations: [0, 1]) {
            ctx.drawLinearGradient(gradient, start: CGPoint(x: ball.midX, y: ball.minY),
                                   end: CGPoint(x: ball.midX, y: ball.maxY), options: [])
        }
        ctx.restoreGState()
        ctx.setStrokeColor(Self.color(0x93C5FD))
        ctx.setLineWidth(0.7)
        ctx.strokeEllipse(in: ball.insetBy(dx: 0.35, dy: 0.35))
        ctx.translateBy(x: ball.minX + 3, y: ball.minY + 3)
        ctx.scaleBy(x: 10.0 / 16, y: 10.0 / 16)
        ctx.setFillColor(Self.color(0xFFFFFF))
        ctx.addPath(FinrowCursorPaths.globe)
        ctx.drawPath(using: .eoFill)
        ctx.restoreGState()
    }

    private func draw(_ layer: CursorReferenceArt.Layer, in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: layer.offset.x, y: layer.offset.y)
        ctx.setAlpha(layer.opacity)
        ctx.setLineJoin(layer.pixel ? .miter : .round)
        ctx.setLineCap(.round)
        ctx.setLineWidth(layer.width)
        ctx.setLineDash(phase: 0, lengths: layer.dash)
        ctx.setShouldAntialias(!layer.pixel)
        if layer.metal {
            ctx.saveGState()
            ctx.addPath(layer.path)
            ctx.clip()
            let box = layer.path.boundingBoxOfPath
            if let space = CGColorSpace(name: CGColorSpace.sRGB),
               let gradient = CGGradient(colorsSpace: space,
                 colors: [0xFFFFFF, 0xD6E0EC, 0x8191A7, 0xF7FBFF, 0xA1B0C3].map { Self.color(UInt32($0)) } as CFArray,
                 locations: [0, 0.38, 0.52, 0.68, 1]) {
                ctx.drawLinearGradient(gradient, start: box.origin,
                                       end: CGPoint(x: box.minX + 0.85 * box.width, y: box.maxY),
                                       options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            ctx.restoreGState()
        } else if let fill = layer.fill {
            ctx.setFillColor(Self.color(fill))
            ctx.addPath(layer.path)
            ctx.fillPath()
        }
        if let stroke = layer.stroke {
            ctx.setStrokeColor(Self.color(stroke))
            ctx.addPath(layer.path)
            ctx.strokePath()
        }
        ctx.restoreGState()
    }
}
