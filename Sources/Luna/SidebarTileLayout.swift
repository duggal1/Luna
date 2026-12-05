import CoreGraphics

/// Shared geometry for visible pins, space previews and drag targets.
enum SidebarTileLayout {
    static func columns(room: CGFloat, height: CGFloat, gap: CGFloat, compact: Bool) -> Int {
        if compact { return 1 }
        return min(3, max(1, Int((max(0, room) + gap) / (max(1, height) + gap))))
    }
    static func cells(count: Int, room: CGFloat, height: CGFloat, gap: CGFloat, compact: Bool) -> [CGRect] {
        guard count > 0 else { return [] }
        let across = columns(room: room, height: height, gap: gap, compact: compact)
        let width = max(1, floor((room - CGFloat(across - 1) * gap) / CGFloat(across)))
        let tall = min(height, width)
        return (0..<count).map { index in
            CGRect(x: CGFloat(index % across) * (width + gap),
                   y: CGFloat(index / across) * (tall + gap), width: width, height: tall)
        }
    }
}
