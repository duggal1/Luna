import SwiftUI
import SearchPluginAPI

/// The devtools' slider: it snaps to `step`, but draws tick marks only
/// when there are few of them (`maximumTicks` or fewer stops). Many ticks
/// crowd into a smudged line under the track, so then it snaps without
/// showing any.
struct DeveloperSlider: View {
    static let maximumTicks = 10

    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil

    init(value: Binding<Double>, in range: ClosedRange<Double>, step: Double? = nil) {
        _value = value
        self.range = range
        self.step = step
    }

    /// Whether a slider over `range` in `step`s shows its ticks.
    static func showsTicks(range: ClosedRange<Double>, step: Double?) -> Bool {
        guard let step, step > 0 else { return false }
        return ((range.upperBound - range.lowerBound) / step).rounded() <= Double(maximumTicks)
    }

    /// `value` snapped to the nearest step from the range's start, kept in range.
    static func snap(_ value: Double, range: ClosedRange<Double>, step: Double?) -> Double {
        guard let step, step > 0 else { return value }
        let snapped = range.lowerBound + ((value - range.lowerBound) / step).rounded() * step
        return min(max(snapped, range.lowerBound), range.upperBound)
    }

    var body: some View {
        SurfaceScrubber(value: $value, in: range, step: step, label: "",
                        track: Palette.ground, fill: Palette.wash, ink: Palette.ink,
                        ticks: Self.showsTicks(range: range, step: step) ? max(0, Int((range.upperBound - range.lowerBound) / (step ?? 1)) - 1) : 0)
    }
}
