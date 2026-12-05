import AppKit
import SwiftUI

/// Theme pigments are opaque sRGB. Edits preview locally and commit once,
/// avoiding repeated background renders while the user scrubs a channel.
struct LunaColorChoice: View {
    let title: String
    @Binding var selection: Color
    @State private var expanded = false
    @State private var hex = ""
    @State private var hue = 0.0
    @State private var saturation = 0.0
    @State private var brightness = 0.0

    init(_ title: String, selection: Binding<Color>) {
        self.title = title
        _selection = selection
    }

    private var pigment: Color { Color(hue: hue, saturation: saturation, brightness: brightness) }
    private var validHex: String? {
        let raw = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = raw.hasPrefix("#") ? String(raw.dropFirst()) : raw
        guard digits.count == 6, digits.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) }) else { return nil }
        return "#" + digits.uppercased()
    }

    private func load(_ color: Color) {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        rgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        hue = Double(h); saturation = Double(s); brightness = Double(b)
        hex = color.hex
    }

    private func channel(_ value: Binding<Double>) -> Binding<Double> {
        Binding(get: { value.wrappedValue }, set: {
            value.wrappedValue = $0
            hex = pigment.hex
        })
    }

    var body: some View {
        Button {
            load(selection)
            expanded.toggle()
        } label: {
            HStack(spacing: 8) {
                Color.clear.frame(width: 20, height: 20)
                    .lunaSurface(Circle(), selection, depth: .badge)
                Text(title).font(.system(size: 12, weight: .medium))
                LunaPixelIcon(name: "chevron.down").frame(width: 9, height: 9)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .lunaSurface(Capsule(), Palette.nested, depth: .recessed)
        }
        .buttonStyle(LunaPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(selection.hex)
        .popover(isPresented: $expanded, arrowEdge: .bottom) {
            VStack(spacing: 12) {
                Color.clear.frame(height: 64)
                    .lunaSurface(RoundedRectangle(cornerRadius: 16), pigment)
                    .accessibilityLabel("Colour preview")
                    .accessibilityValue(pigment.hex)
                LunaScrubber(value: channel($hue), range: 0...1, step: 0.005, label: "Hue", percent: true)
                LunaScrubber(value: channel($saturation), range: 0...1, step: 0.01, label: "Saturation", percent: true)
                LunaScrubber(value: channel($brightness), range: 0...1, step: 0.01, label: "Brightness", percent: true)
                TextField("Hex colour", text: $hex)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13).monospacedDigit())
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .lunaSurface(Capsule(), Palette.nested, depth: .recessed)
                    .onSubmit { if let validHex { load(Color(hex: validHex)) } }
                if validHex == nil {
                    Text("Use six hex digits").font(.system(size: 11)).foregroundStyle(Palette.unsafe)
                }
                Button {
                    guard let validHex else { return }
                    selection = Color(hex: validHex)
                    expanded = false
                } label: {
                    Text("Apply").font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.actionInk)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .lunaSurface(Capsule(), Palette.action, depth: .action)
                }
                .buttonStyle(LunaPressStyle())
                .disabled(validHex == nil)
            }
            .padding(12)
            .frame(width: 252)
            .lunaSurface(RoundedRectangle(cornerRadius: 20), Palette.raised)
            .popoverGround()
            .onExitCommand { expanded = false }
        }
    }
}
