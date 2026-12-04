import AppKit
import CoreGraphics

/// App-local system cursor substitution. Reuse the exact Standard vector
/// art already checked in from custom-cursor.html. Never hide the system
/// pointer or move it, and never replace text/resize/crosshair cursors.
@MainActor
enum LunaStandardCursor {
    static let side: CGFloat = 24
    private static var cache: [AgentPointerMode: NSCursor] = [:]
    private static var monitor: Any?
    private static var scheduled = false

    static func cursor(_ mode: AgentPointerMode) -> NSCursor {
        if let cached = cache[mode] { return cached }
        let layers = CursorReferenceArt.layers(style: .standard, mode: mode)
        let scale = side / 48
        let image = NSImage(size: NSSize(width: side, height: side), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.scaleBy(x: scale, y: scale)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            for layer in layers {
                context.addPath(layer.path)
                if let fill = layer.fill {
                    context.setFillColor(AgentCursorGlyph.color(fill))
                    if let stroke = layer.stroke {
                        context.setStrokeColor(AgentCursorGlyph.color(stroke))
                        context.setLineWidth(layer.width)
                        context.drawPath(using: .fillStroke)
                    } else { context.fillPath() }
                } else if let stroke = layer.stroke {
                    context.setStrokeColor(AgentCursorGlyph.color(stroke))
                    context.setLineWidth(layer.width)
                    context.strokePath()
                }
            }
            context.restoreGState()
            return true
        }
        let tip = mode.referenceHotspot(style: .standard)
        let result = NSCursor(image: image, hotSpot: NSPoint(x: tip.x * scale, y: tip.y * scale))
        cache[mode] = result
        return result
    }

    static func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [
            .mouseMoved, .mouseEntered, .cursorUpdate, .leftMouseDown,
            .leftMouseDragged, .leftMouseUp
        ]) { event in
            if let window = event.window, window.isVisible,
               window.frame.contains(NSEvent.mouseLocation), !scheduled {
                scheduled = true
                DispatchQueue.main.async {
                    scheduled = false
                    guard NSApp.isActive, window.isVisible,
                          window.frame.contains(NSEvent.mouseLocation) else { return }
                    let current = NSCursor.current
                    let modes: [(NSCursor, AgentPointerMode)] = [
                        (.arrow, .arrow), (.pointingHand, .hand),
                        (.openHand, .grab), (.closedHand, .grabbing)
                    ]
                    if let match = modes.first(where: { current === $0.0 }) {
                        cursor(match.1).set()
                    }
                }
            }
            return event
        }
    }
}
