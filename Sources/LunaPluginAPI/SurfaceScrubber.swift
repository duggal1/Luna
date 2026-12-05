import SwiftUI

/// A filled capsule scrubber shared by the browser and both developer tools packages.
/// Pointer changes are immediate; expensive consumers can defer their commit until editing ends.
public struct SurfaceScrubber: View {
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double?
    private let label: String
    private let track: Color
    private let fill: Color
    private let ink: Color
    private let ticks: Int
    private let animationsEnabled: Bool
    @Environment(\.displayScale) private var displayScale
    @GestureState private var gestureActive = false
    private let format: (Double) -> String
    private let onEditingChanged: (Bool) -> Void
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focused: Bool
    @State private var dragging = false
    @State private var hovering = false

    public init(value: Binding<Double>, in range: ClosedRange<Double>, step: Double? = nil,
                label: String, track: Color, fill: Color, ink: Color, ticks: Int = 0,
                animationsEnabled: Bool = true,
                format: @escaping (Double) -> String = { $0.formatted(.number.precision(.fractionLength(0...2))) },
                onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
        _value = value
        self.range = range
        self.step = step
        self.label = label
        self.track = track
        self.fill = fill
        self.ink = ink
        self.ticks = min(max(ticks, 0), 10)
        self.animationsEnabled = animationsEnabled
        self.format = format
        self.onEditingChanged = onEditingChanged
    }

    private var span: Double { range.upperBound - range.lowerBound }
    private var increment: Double { step.flatMap { $0 > 0 && $0.isFinite ? $0 : nil } ?? span / 100 }
    private var fraction: Double {
        guard span.isFinite, span > 0, value.isFinite else { return 0 }
        return min(max((value - range.lowerBound) / span, 0), 1)
    }

    public static func snapped(_ candidate: Double, in range: ClosedRange<Double>, step: Double?) -> Double {
        guard candidate.isFinite else { return range.lowerBound }
        let bounded = min(max(candidate, range.lowerBound), range.upperBound)
        guard let step, step.isFinite, step > 0, bounded > range.lowerBound, bounded < range.upperBound else { return bounded }
        return min(max(range.lowerBound + ((bounded - range.lowerBound) / step).rounded() * step,
                       range.lowerBound), range.upperBound)
    }

    private func update(_ next: Double) {
        let target = Self.snapped(next, in: range, step: step)
        if target != value { value = target }
    }

    private func adjust(_ target: Double) {
        guard enabled, span > 0 else { return }
        onEditingChanged(true)
        update(target)
        onEditingChanged(false)
    }

    public var body: some View {
        GeometryReader { geometry in
            let width = max(1, geometry.size.width)
            let scale = max(1, displayScale)
            let position = min(width, (CGFloat(fraction) * width * scale).rounded() / scale)
            ZStack(alignment: .leading) {
                Capsule().fill(track.shadow(.inner(color: .black.opacity(scheme == .dark ? 0.65 : 0.13), radius: 6, y: 3))
                    .shadow(.inner(color: .white.opacity(scheme == .dark ? 0.025 : 0.7), radius: 4, y: -2)))
                Capsule().fill(fill.shadow(.inner(color: .white.opacity(scheme == .dark ? 0.035 : 0.28), radius: 5, y: 2))
                    .shadow(.inner(color: .black.opacity(scheme == .dark ? 0.30 : 0.12), radius: 5, y: -2)))
                    .frame(width: width)
                    .offset(x: position - width)
                if ticks > 0 {
                    ForEach(1...ticks, id: \.self) { tick in
                        Capsule().fill(ink.opacity(0.24)).frame(width: 1, height: 5)
                            .position(x: width * CGFloat(tick) / CGFloat(ticks + 1), y: geometry.size.height / 2)
                    }
                }
                HStack {
                    if !label.isEmpty { Text(label).lineLimit(1) }
                    Spacer(minLength: 6)
                    Text(format(value)).monospacedDigit().lineLimit(1)
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ink)
                .padding(.horizontal, 10)
                .allowsHitTesting(false)
                Capsule().fill(ink.opacity(dragging || hovering ? 0.80 : 0.50))
                    .frame(width: 2, height: dragging || hovering ? 18 : 12)
                    .animation(reduced || !animationsEnabled ? nil : .timingCurve(0.16, 1, 0.3, 1, duration: 0.12), value: dragging || hovering)
                    .position(x: min(max(position, 5), max(5, width - 5)), y: geometry.size.height / 2)
                    .allowsHitTesting(false)
            }
            .clipShape(Capsule())
            .contentShape(Capsule())
            .overlay { if focused { Capsule().strokeBorder(ink.opacity(0.7), lineWidth: 2).allowsHitTesting(false) } }
            .gesture(DragGesture(minimumDistance: 0)
                .updating($gestureActive) { _, active, _ in active = true }
                .onChanged { event in
                    guard enabled, span > 0 else { return }
                    if !dragging { dragging = true; focused = true; onEditingChanged(true) }
                    update(range.lowerBound + Double(min(max(event.location.x / width, 0), 1)) * span)
                }
                .onEnded { _ in finishEditing() })
            .onHover { hovering = enabled && $0 }
        }
        .frame(height: 32)
        .opacity(enabled ? 1 : 0.4)
        .focusable(enabled)
        .focusEffectDisabled()
        .focused($focused)
        .onKeyPress(.leftArrow) { adjust(value - increment); return .handled }
        .onKeyPress(.rightArrow) { adjust(value + increment); return .handled }
        .onKeyPress(.downArrow) { adjust(value - increment); return .handled }
        .onKeyPress(.upArrow) { adjust(value + increment); return .handled }
        .onKeyPress(.home) { adjust(range.lowerBound); return .handled }
        .onKeyPress(.end) { adjust(range.upperBound); return .handled }
        .onChange(of: enabled) { _, active in if !active { finishEditing() } }
        .onChange(of: gestureActive) { _, active in if !active { finishEditing() } }
        .onDisappear { finishEditing() }
        .animation(reduced || !animationsEnabled || dragging ? nil : .timingCurve(0.16, 1, 0.3, 1, duration: 0.12), value: fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label.isEmpty ? "Value" : label)
        .accessibilityValue(format(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: adjust(value + increment)
            case .decrement: adjust(value - increment)
            @unknown default: break
            }
        }
    }

    private func finishEditing() {
        guard dragging else { return }
        dragging = false
        onEditingChanged(false)
    }
}
