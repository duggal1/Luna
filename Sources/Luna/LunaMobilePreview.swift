import SwiftUI

/// Real responsive viewport sizing of Luna's existing native WebKit view.
/// This is not an iOS simulator or a Blink engine emulation.
enum LunaMobileDevice: String, CaseIterable, Identifiable {
    case iPhone13 = "iPhone 13"
    case iPhone16 = "iPhone 16"
    case iPhone16ProMax = "iPhone 16 Pro Max"
    case iPhoneSE = "iPhone SE"
    var id: String { rawValue }
    var width: CGFloat {
        switch self {
        case .iPhone13: return 390
        case .iPhone16: return 393
        case .iPhone16ProMax: return 440
        case .iPhoneSE: return 375
        }
    }
    var height: CGFloat {
        switch self {
        case .iPhone13: return 844
        case .iPhone16: return 852
        case .iPhone16ProMax: return 956
        case .iPhoneSE: return 667
        }
    }
}

extension Browser {
    func toggleMobilePreview() {
        guard active?.isWeb == true else { announce("Open a website first"); return }
        withAnimation(Motion.glide) { mobilePreview = mobilePreview == nil ? .iPhone16 : nil }
    }
}

struct LunaMobileToolbar: View {
    @ObservedObject var browser: Browser
    let device: LunaMobileDevice
    @State private var expanded = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(Motion.quick) { expanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "iphone")
                    Text(device.rawValue)
                    Image(systemName: "chevron.down").font(.system(size: 10))
                }
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .lunaSurface(Capsule(), Palette.nested)
            }
            .buttonStyle(LunaPressStyle())
            .popover(isPresented: $expanded, arrowEdge: .bottom) {
                VStack(spacing: 4) {
                    ForEach(LunaMobileDevice.allCases) { item in
                        Button {
                            browser.mobilePreview = item
                            expanded = false
                        } label: {
                            HStack {
                                Text(item.rawValue)
                                Spacer()
                                if item == device { Image(systemName: "checkmark") }
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 36)
                            .lunaSurface(Capsule(), item == device ? Palette.nestedHover : Palette.raised)
                        }
                        .buttonStyle(LunaPressStyle())
                    }
                }
                .padding(8).frame(width: 220)
                .popoverGround()
            }
            Text("\(Int(device.width)) × \(Int(device.height))")
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(Palette.muted)
            Spacer()
            Button { browser.toggleMobilePreview() } label: {
                LunaPixelIcon(name: "xmark")
                    .frame(width: 13, height: 13)
                    .padding(10)
                    .lunaSurface(Capsule(), Palette.nested)
            }
            .buttonStyle(LunaPressStyle())
            .accessibilityLabel("Close mobile preview")
        }
        .foregroundStyle(Palette.ink)
        .padding(8)
        .lunaSurface(RoundedRectangle(cornerRadius: 20, style: .continuous), Palette.card)
    }
}
