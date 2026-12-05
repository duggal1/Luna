import SwiftUI
import AppKit
import CoreText

enum LunaFontFamily: String, CaseIterable, Hashable {
    case inter, instrumentSans, openSans, manrope
    var title: String {
        switch self {
        case .inter: return "Inter"
        case .instrumentSans: return "Instrument Sans"
        case .openSans: return "Open Sans"
        case .manrope: return "Manrope"
        }
    }
    var asset: String { rawValue }
}

// Read the actual variable-font weight axis rather than approximating 450.
@MainActor
enum LunaTypography {
    static let weights = [400, 450, 500]
    private struct Key: Hashable {
        let family: LunaFontFamily
        let size: CGFloat
        let weight: Int
    }
    private static var fonts: [Key: Font] = [:]
    private static var descriptors: [LunaFontFamily: CTFontDescriptor] = [:]

    static func weight(_ value: Int) -> Int {
        weights.min { abs(Double($0) - Double(value)) < abs(Double($1) - Double(value)) } ?? 450
    }

    static func font(family: LunaFontFamily, size: CGFloat, weight raw: Int) -> Font {
        let weight = self.weight(raw)
        let key = Key(family: family, size: size, weight: weight)
        if let font = fonts[key] { return font }
        let font: Font
        if let descriptor = descriptor(for: family) {
            let axis = NSNumber(value: 0x77676874) // 'wght'
            let variation = [axis: NSNumber(value: weight)]
            let attrs = [kCTFontVariationAttribute as String: variation] as CFDictionary
            let varied = CTFontDescriptorCreateCopyWithAttributes(descriptor, attrs)
            font = Font(CTFontCreateWithFontDescriptor(varied, size, nil))
        } else {
            font = .system(size: size, weight: weight == 500 ? .medium : .regular)
        }
        if fonts.count >= 256 { fonts.removeAll(keepingCapacity: true) }
        fonts[key] = font
        return font
    }

    private static func descriptor(for family: LunaFontFamily) -> CTFontDescriptor? {
        if let cached = descriptors[family] { return cached }
        guard let url = Bundle.main.url(forResource: family.asset, withExtension: "ttf", subdirectory: "Fonts"),
              let descriptorsFromFile = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let descriptor = descriptorsFromFile.first else { return nil }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        descriptors[family] = descriptor
        return descriptor
    }
}

private struct LunaFontModifier: ViewModifier {
    @AppStorage("luna.font.family", store: Store.settings) private var family = LunaFontFamily.inter.rawValue
    @AppStorage("luna.font.weight", store: Store.settings) private var weight = 450
    let size: CGFloat
    func body(content: Content) -> some View {
        content.font(LunaTypography.font(family: LunaFontFamily(rawValue: family) ?? .inter, size: size, weight: weight))
    }
}

extension View {
    func lunaFont(size: CGFloat) -> some View {
        modifier(LunaFontModifier(size: size))
    }
}

struct LunaTypographyControls: View {
    @AppStorage("luna.font.family", store: Store.settings) private var family = LunaFontFamily.inter.rawValue
    @AppStorage("luna.font.weight", store: Store.settings) private var weight = 450
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Font").lunaFont(size: 13)
                Spacer()
                LunaChoice(selection: $family, options: LunaFontFamily.allCases.map { ($0.rawValue, $0.title) })
                    .environment(\.settingControlLabel, "Font")
            }
            HStack {
                Text("Weight").lunaFont(size: 13)
                Spacer()
                Segmented(options: LunaTypography.weights.map { ($0, String($0)) }, selection: $weight)
                    .accessibilityLabel("Font weight")
            }
            Text("The quiet side of the web.")
                .lunaFont(size: 16)
                .foregroundStyle(Palette.ink)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lunaSurface(RoundedRectangle(cornerRadius: 12), Palette.control, depth: .recessed)
        }
    }
}
