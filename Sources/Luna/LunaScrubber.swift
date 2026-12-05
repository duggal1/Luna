import SwiftUI
import SearchPluginAPI

struct LunaScrubber: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    var label: String = ""
    var unit: String = ""
    var percent = false
    var onEditingChanged: (Bool) -> Void = { _ in }
    @Environment(\.settingControlLabel) private var controlLabel
    var body: some View {
        SurfaceScrubber(value: $value, in: range, step: step,
                        label: label.isEmpty ? controlLabel : label,
                        track: Palette.control, fill: Palette.scrubFill, ink: Palette.ink,
                        animationsEnabled: !Motion.reduced,
                        format: { number in
                            if percent { return "\(Int((number * 100).rounded()))%" }
                            return number.formatted(.number.precision(.fractionLength(0...2))) + unit
                        }, onEditingChanged: onEditingChanged)
            .lunaPointer()
    }
}
