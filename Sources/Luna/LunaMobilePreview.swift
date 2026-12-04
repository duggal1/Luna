import SwiftUI

/// Logical display presets, not a device simulator. The live desktop WebKit
/// view is given these layout dimensions; the decorative phone shell adds
/// no padding or scaling to that view.
enum LunaMobileDevice: String, CaseIterable, Identifiable {
    case iPhone17ProMax = "iPhone 17 Pro Max"
    case iPhone17Pro = "iPhone 17 Pro"
    case iPhone17 = "iPhone 17"
    case iPhoneAir = "iPhone Air"
    case iPhone17e = "iPhone 17e"
    case iPhone16ProMax = "iPhone 16 Pro Max"
    case iPhone16Pro = "iPhone 16 Pro"
    case iPhone16Plus = "iPhone 16 Plus"
    case iPhone16 = "iPhone 16"
    case iPhone16e = "iPhone 16e"
    case iPhone15ProMax = "iPhone 15 Pro Max"
    case iPhone15Pro = "iPhone 15 Pro"
    case iPhone15Plus = "iPhone 15 Plus"
    case iPhone15 = "iPhone 15"
    case iPhone14ProMax = "iPhone 14 Pro Max"
    case iPhone14Pro = "iPhone 14 Pro"
    case iPhone14Plus = "iPhone 14 Plus"
    case iPhone14 = "iPhone 14"
    case iPhone13ProMax = "iPhone 13 Pro Max"
    case iPhone13Pro = "iPhone 13 Pro"
    case iPhone13 = "iPhone 13"
    case iPhone13Mini = "iPhone 13 mini"
    case iPhoneSE = "iPhone SE (3rd gen)"

    enum Cutout: Equatable { case island, notch, homeButton }
    var id: String { rawValue }
    var size: CGSize {
        switch self {
        case .iPhone17ProMax: return CGSize(width: 440, height: 956)
        case .iPhone17Pro: return CGSize(width: 402, height: 874)
        case .iPhone17: return CGSize(width: 402, height: 874)
        case .iPhoneAir: return CGSize(width: 420, height: 912)
        case .iPhone17e: return CGSize(width: 390, height: 844)
        case .iPhone16ProMax: return CGSize(width: 440, height: 956)
        case .iPhone16Pro: return CGSize(width: 402, height: 874)
        case .iPhone16Plus: return CGSize(width: 430, height: 932)
        case .iPhone16: return CGSize(width: 393, height: 852)
        case .iPhone16e: return CGSize(width: 390, height: 844)
        case .iPhone15ProMax: return CGSize(width: 430, height: 932)
        case .iPhone15Pro: return CGSize(width: 393, height: 852)
        case .iPhone15Plus: return CGSize(width: 430, height: 932)
        case .iPhone15: return CGSize(width: 393, height: 852)
        case .iPhone14ProMax: return CGSize(width: 430, height: 932)
        case .iPhone14Pro: return CGSize(width: 393, height: 852)
        case .iPhone14Plus: return CGSize(width: 428, height: 926)
        case .iPhone14: return CGSize(width: 390, height: 844)
        case .iPhone13ProMax: return CGSize(width: 428, height: 926)
        case .iPhone13Pro: return CGSize(width: 390, height: 844)
        case .iPhone13: return CGSize(width: 390, height: 844)
        case .iPhone13Mini: return CGSize(width: 375, height: 812)
        case .iPhoneSE: return CGSize(width: 375, height: 667)
        }
    }
    var width: CGFloat { size.width }
    var height: CGFloat { size.height }
    var cutout: Cutout {
        switch self {
        case .iPhone17e, .iPhone16e, .iPhone14Plus, .iPhone14, .iPhone13ProMax, .iPhone13Pro, .iPhone13, .iPhone13Mini: return .notch
        case .iPhoneSE: return .homeButton
        default: return .island
        }
    }
    var bezel: CGFloat { cutout == .homeButton ? 12 : 9 }
    var topChrome: CGFloat { cutout == .homeButton ? 42 : 48 }
    var bottomChrome: CGFloat { cutout == .homeButton ? 52 : 20 }
    var shellRadius: CGFloat { cutout == .homeButton ? 32 : 56 }
    func fit(in room: CGSize) -> CGFloat {
        min(1, max(0, min((room.width - 24) / shellSize.width, (room.height - 24) / shellSize.height)))
    }
    var shellSize: CGSize {
        CGSize(width: width + 2 * bezel, height: height + topChrome + bottomChrome)
    }
}

/// The reference iPhoneFrame translated into native filled SwiftUI shapes.
/// Dark mode uses neutral-950/black material separation, never a stroke,
/// simulated edge highlight, outer shadow or a CSS border. The top/bottom
/// decorative regions live outside the interactive WebKit content.
struct LunaIPhoneFrame<Content: View>: View {
    let device: LunaMobileDevice
    @ViewBuilder let content: () -> Content
    @Environment(\.colorScheme) private var scheme

    private var shell: Color { scheme == .dark ? Color(red: 39.0/255, green: 39.0/255, blue: 42.0/255) : .black }
    private var screenRadius: CGFloat { device.cutout == .homeButton ? 4 : device.shellRadius - device.bezel - 6 }

    var body: some View {
        VStack(spacing: 0) {
            top
                .frame(height: device.topChrome)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            content()
                .frame(width: device.width, height: device.height)
                .clipShape(RoundedRectangle(cornerRadius: screenRadius, style: .continuous))
            bottom
                .frame(height: device.bottomChrome)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, device.bezel)
        .frame(width: device.shellSize.width, height: device.shellSize.height)
        .background {
            RoundedRectangle(cornerRadius: device.shellRadius, style: .continuous)
                .fill(shell)
        }
        .accessibilityLabel(device.rawValue + " preview")
    }

    @ViewBuilder private var top: some View {
        switch device.cutout {
        case .island:
            Capsule()
                .fill(Color.black)
                .frame(width: device.shellSize.width * 96 / 340, height: 28)
                .overlay(alignment: .trailing) {
                    Circle().fill(Color(red: 20.0/255, green: 20.0/255, blue: 20.0/255))
                        .frame(width: 5, height: 5)
                        .padding(.trailing, 12)
                }
        case .notch:
            UnevenRoundedRectangle(topLeadingRadius: 5, bottomLeadingRadius: 16,
                                   bottomTrailingRadius: 16, topTrailingRadius: 5)
                .fill(Color.black)
                .frame(width: min(156, device.width * 0.4), height: 28)
        case .homeButton:
            Capsule().fill(Color(red: 23.0/255, green: 23.0/255, blue: 23.0/255))
                .frame(width: 46, height: 5)
        }
    }

    @ViewBuilder private var bottom: some View {
        if device.cutout == .homeButton {
            Circle()
                .fill(Color(red: 23.0/255, green: 23.0/255, blue: 23.0/255))
                .frame(width: 33, height: 33)
        } else {
            Capsule()
                .fill(Color.white.opacity(0.42))
                .frame(width: device.width * 0.34, height: 4)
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
                    LunaPixelIcon(name: "chevron.down").frame(width: 10, height: 10)
                }
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .lunaSurface(Capsule(), Palette.nested)
            }
            .buttonStyle(LunaPressStyle())
            .popover(isPresented: $expanded, arrowEdge: .bottom) {
                ScrollView {
                    LazyVStack(spacing: 4) {
                    ForEach(LunaMobileDevice.allCases) { item in
                        Button {
                            browser.mobilePreview = item
                            expanded = false
                        } label: {
                            HStack {
                                Text(item.rawValue).lineLimit(1)
                                Spacer()
                                Text("\(Int(item.width))×\(Int(item.height))")
                                    .font(.system(size: 10).monospacedDigit())
                                    .foregroundStyle(Palette.muted)
                                if item == device { LunaPixelIcon(name: "checkmark").frame(width: 12, height: 12) }
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 36)
                            .lunaSurface(Capsule(), item == device ? Palette.nestedHover : Palette.raised)
                        }
                        .buttonStyle(LunaPressStyle())
                    }
                    }
                    .padding(8)
                }
                .frame(width: 260, height: 360)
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
