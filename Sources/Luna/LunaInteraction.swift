import AppKit
import SwiftUI
import AVFoundation

// Native material: Lumen's FrostView uses an active, non-emphasized popover
// NSVisualEffectView. Use withinWindow over web content; avoid capturing it.
struct LunaFrost: View {
    var strong = false
    var withinWindow = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduced

    var body: some View {
        ZStack {
            if reduced {
                strong ? Palette.raised : Palette.card
            } else {
                LunaMaterial(withinWindow: withinWindow)
                (scheme == .dark ? Color.black : Color.white)
                    .opacity(strong ? 0.78 : 0.54)
                Palette.raised.opacity(strong ? 0.22 : 0.12)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct LunaMaterial: NSViewRepresentable {
    let withinWindow: Bool
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.state = .active
        view.isEmphasized = false
        view.blendingMode = withinWindow ? .withinWindow : .behindWindow
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.blendingMode = withinWindow ? .withinWindow : .behindWindow
    }
}

// The native cursor is installed via cursor rectangles rather than a global
// push/pop stack. Disabled controls do not advertise an active cursor.
private struct LunaPointerRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> Region { Region() }
    func updateNSView(_ view: Region, context: Context) {}
    final class Region: NSView {
        override func resetCursorRects() { addCursorRect(bounds, cursor: LunaStandardCursor.cursor(.hand)) }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}

private struct LunaPointerModifier: ViewModifier {
    @Environment(\.isEnabled) private var enabled
    func body(content: Content) -> some View {
        content.overlay {
            if enabled { LunaPointerRegion().allowsHitTesting(false) }
        }
    }
}

extension View {
    func lunaPointer() -> some View { modifier(LunaPointerModifier()) }
}

// No sound on programmatic state changes. Short cached cues play only from
// pointer entry and real button presses; the setting persists per browser.
@MainActor
final class LunaSounds: ObservableObject {
    static let shared = LunaSounds()
    static let key = "luna.interfaceSounds"
    @Published var enabled: Bool {
        didSet {
            Store.settings.set(enabled, forKey: Self.key)
            if enabled { prepare() } else { players.values.forEach { $0.stop() } }
        }
    }
    private var players: [String: AVAudioPlayer] = [:]
    private var lastHover = Date.distantPast
    private init() {
        enabled = Store.settings.object(forKey: Self.key) as? Bool ?? true
        if enabled { prepare() }
    }

    private func prepare() {
        _ = player("click-soft-contact", volume: 0.52)
        _ = player("classic-hover", volume: 0.22)
    }

    static func press() { shared.play("click-soft-contact", volume: 0.52) }
    static func hover() {
        let selfRef = shared
        guard selfRef.enabled, Date().timeIntervalSince(selfRef.lastHover) > 0.12 else { return }
        selfRef.lastHover = Date()
        selfRef.play("classic-hover", volume: 0.22)
    }

    private func player(_ name: String, volume: Swift.Float) -> AVAudioPlayer? {
        if players[name] == nil,
           let url = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.volume = volume
            player.prepareToPlay()
            players[name] = player
        }
        return players[name]
    }

    private func play(_ name: String, volume: Swift.Float) {
        guard enabled, let player = player(name, volume: volume) else { return }
        player.currentTime = 0
        player.play()
    }
}

@MainActor
struct LunaPressStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.lunaSurfacePressed, configuration.isPressed && enabled)
            .scaleEffect(configuration.isPressed && enabled && !reduced && !Motion.reduced ? Motion.give : 1)
            .opacity(enabled ? 1 : 0.40)
            .animation(reduced ? nil : Motion.press(configuration.isPressed), value: configuration.isPressed)
            .lunaPointer()
            .onHover { if $0 && enabled { LunaSounds.hover() } }
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed && enabled { LunaSounds.press() }
            }
    }
}

// Original 9 × 9 bitmap geometry for core browser chrome. Unknown glyphs
// retain their existing semantic system icon until an equivalent is drawn.
struct LunaPixelIcon: View {
    let name: String
    @Environment(\.displayScale) private var displayScale
    private var pattern: [String]? {
        switch name {
        case "chevron.left": return ["000010000","000110000","001100000","011000000","110000000","011000000","001100000","000110000","000010000"]
        case "chevron.right": return ["000010000","000011000","000001100","000000110","000000011","000000110","000001100","000011000","000010000"]
        case "plus": return ["000000000","000010000","000010000","000010000","011111110","000010000","000010000","000010000","000000000"]
        case "minus": return ["000000000","000000000","000000000","000000000","011111110","000000000","000000000","000000000","000000000"]
        case "ellipsis": return ["000000000","000000000","000000000","000000000","010010010","000000000","000000000","000000000","000000000"]
        case "xmark": return ["000000000","010000010","001000100","000101000","000010000","000101000","001000100","010000010","000000000"]
        case "arrow.clockwise": return ["001111000","011001010","110000110","100000111","100000000","100000001","110000011","011001110","001111100"]
        case "sidebar.left": return ["000000000","011111110","010100010","010100010","010100010","010100010","010100010","011111110","000000000"]
        case "sidebar.right": return ["000000000","011111110","010001010","010001010","010001010","010001010","010001010","011111110","000000000"]
        case "house", "house.fill": return ["000010000","000111000","001101100","011000110","110000011","010000010","010111010","010101010","011101110"]
        case "bookmark.fill": return ["011111110","011111110","011111110","011111110","011111110","011111110","011111110","011101110","011000110"]
        case "bookmark": return ["011111110","010000010","010000010","010000010","010000010","010000010","010010010","010101010","011000110"]
        case "magnifyingglass": return ["001110000","010001000","100000100","100000100","100000100","010001000","001110100","000000010","000000001"]
        case "chevron.down": return ["000000000","000000000","100000001","110000011","011000110","001101100","000111000","000010000","000000000"]
        case "chevron.up": return ["000000000","000010000","000111000","001101100","011000110","110000011","100000001","000000000","000000000"]
        case "arrow.down": return ["000010000","000010000","000010000","000010000","100010001","010010010","001010100","000111000","000010000"]
        case "square": return ["000000000","011111110","010000010","010000010","010000010","010000010","010000010","011111110","000000000"]
        case "textformat.size": return ["111110000","001000000","001000000","001001111","001000110","001000110","001001010","001001111","000001001"]
        case "checkmark": return ["000000000","000000000","000000010","000000110","010001100","011011000","001110000","000100000","000000000"]
        case "folder": return ["000000000","111100000","100111111","100000001","100000001","100000001","100000001","111111111","000000000"]
        case "gearshape": return ["000101000","001111100","011000110","110000011","010010010","110000011","011000110","001111100","000101000"]
        case "globe": return ["001111100","010010010","100010001","100010001","111111111","100010001","100010001","010010010","001111100"]
        case "lock": return ["000111000","001000100","001000100","011111110","010000010","010010010","010010010","010000010","011111110"]
        case "doc": return ["011111000","010001100","010001010","010001110","010000010","010111010","010000010","010111010","011111110"]
        case "clock": return ["001111100","010000010","100010001","100010001","100011101","100000001","100000001","010000010","001111100"]
        case "pin", "pin.fill": return ["001111100","000111000","000111000","001111100","011111110","000010000","000010000","000010000","000010000"]
        case "paintbrush": return ["000000011","000000110","000001100","000011000","000110000","001100000","011000000","111000000","110000000"]
        case "photo.artframe", "photo": return ["111111111","100000001","100001101","100001101","100100001","101110001","111111001","100000001","111111111"]
        case "square.on.square", "square.stack": return ["001111111","001000001","111111101","100000101","100000111","100000100","100000100","100000100","111111100"]
        case "key": return ["011100000","100010000","100010000","011110000","000011000","000001100","000000110","000000011","000000010"]
        case "keyboard": return ["000000000","111111111","100000001","101010101","100000001","101111101","100000001","111111111","000000000"]
        case "sparkle", "sparkles": return ["000010000","000010000","000111000","001111100","111111111","001111100","000111000","000010000","000010000"]
        case "hand.raised": return ["001010100","001010100","001010101","101111101","111111111","111111111","011111110","001111100","001111100"]
        case "puzzlepiece.extension": return ["001100000","001110000","111111100","100000110","100000011","100000110","111111100","000000000","000000000"]
        case "info.circle": return ["001111100","010010010","100000001","100010001","100010001","100010001","100010001","010000010","001111100"]
        default: return nil
        }
    }

    var body: some View {
        if let pattern {
            LunaBitmapShape(rows: pattern, displayScale: displayScale)
                .fill(ForegroundStyle(), style: FillStyle(antialiased: false))
        } else {
            Image(systemName: name).font(.system(size: 12, weight: .medium))
        }
    }
}

private struct LunaBitmapShape: Shape {
    let rows: [String]
    let displayScale: CGFloat
    func path(in rect: CGRect) -> Path {
        let scale = max(1, displayScale)
        let cell = floor(min(rect.width, rect.height) * scale / 9)
        guard cell >= 1 else { return Path() }
        let unit = cell / scale
        let x = (floor((rect.midX - unit * 4.5) * scale)) / scale
        let y = (floor((rect.midY - unit * 4.5) * scale)) / scale
        var path = Path()
        for (row, bits) in rows.enumerated() {
            for (column, bit) in bits.enumerated() where bit == "1" {
                path.addRect(CGRect(x: x + CGFloat(column) * unit, y: y + CGFloat(row) * unit, width: unit, height: unit))
            }
        }
        return path
    }
}

enum LunaAccent {
    static let blue = Color(red: 0.12, green: 0.42, blue: 0.92)
}

/// A shared SwiftUI choice control with Luna-owned rows.
struct LunaChoice<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(Value, String)]
    @Environment(\.settingControlLabel) private var label
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.isEnabled) private var enabled
    @State private var expanded = false
    @State private var hovering = false
    @State private var query = ""
    @State private var highlighted: Int?
    @FocusState private var searchFocused: Bool

    private var title: String { options.first { $0.0 == selection }?.1 ?? "Select" }
    private var filtered: [Int] {
        options.indices.filter { query.isEmpty || options[$0].1.localizedCaseInsensitiveContains(query) }
    }
    private func choose(_ index: Int) {
        guard enabled, options.indices.contains(index) else { return }
        selection = options[index].0
        expanded = false
    }
    private func move(_ delta: Int) {
        let list = filtered
        guard !list.isEmpty else { highlighted = nil; return }
        let next = highlighted.flatMap { list.firstIndex(of: $0) }.map { $0 + delta } ?? (delta > 0 ? 0 : list.count - 1)
        highlighted = list[min(max(0, next), list.count - 1)]
    }

    var body: some View {
        Button {
            query = ""
            highlighted = options.firstIndex { $0.0 == selection }
            expanded.toggle()
        } label: {
            HStack(spacing: 8) {
                Text(title).lineLimit(1)
                LunaPixelIcon(name: expanded ? "chevron.up" : "chevron.down").frame(width: 9, height: 9)
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .lunaSurface(Capsule(), hovering || expanded ? Palette.nestedHover : Palette.nested, depth: .recessed)
        }
        .buttonStyle(LunaPressStyle())
        .onHover { hovering = enabled && $0 }
        .animation(reduced ? nil : Motion.quick, value: hovering)
        .animation(reduced ? nil : Motion.quick, value: expanded)
        .disabled(options.isEmpty)
        .accessibilityLabel(label)
        .accessibilityValue(title)
        .onChange(of: enabled) { _, active in if !active { expanded = false } }
        .popover(isPresented: $expanded, arrowEdge: .bottom) {
            VStack(spacing: 8) {
                if options.count > 8 {
                    TextField("Find an option", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .lunaSurface(Capsule(), Palette.nested, depth: .recessed)
                        .focused($searchFocused)
                        .onChange(of: query) { _, _ in highlighted = filtered.first }
                }
                if filtered.isEmpty {
                    Text("No matching options").font(.system(size: 12)).foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity, minHeight: 44)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(spacing: 2) {
                                ForEach(filtered, id: \.self) { index in
                                    let option = options[index]
                                    Button { choose(index) } label: {
                                        HStack(spacing: 8) {
                                            Text(option.1).lineLimit(2)
                                            Spacer(minLength: 8)
                                            if selection == option.0 {
                                                LunaPixelIcon(name: "checkmark").frame(width: 10, height: 10)
                                            }
                                        }
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Palette.ink)
                                        .padding(.horizontal, 12)
                                        .frame(minHeight: 36)
                                        .lunaSurface(Capsule(), highlighted == index ? Palette.nestedHover : Palette.nested, depth: .recessed)
                                    }
                                    .buttonStyle(LunaPressStyle())
                                    .onHover { if $0 { highlighted = index } }
                                    .animation(reduced ? nil : Motion.quick, value: highlighted == index)
                                    .accessibilityAddTraits(selection == option.0 ? .isSelected : [])
                                    .id(index)
                                }
                            }
                        }
                        .frame(height: min(264, CGFloat(filtered.count * 38)))
                        .onChange(of: highlighted) { _, index in
                            if let index { proxy.scrollTo(index, anchor: nil) }
                        }
                        .onAppear { if let highlighted { proxy.scrollTo(highlighted, anchor: .center) } }
                    }
                }
            }
            .padding(8)
            .frame(width: 244)
            .lunaSurface(RoundedRectangle(cornerRadius: 20), Palette.raised)
            .popoverGround()
            .onAppear { if options.count > 8 { searchFocused = true } }
            .onKeyPress(.downArrow) { move(1); return .handled }
            .onKeyPress(.upArrow) { move(-1); return .handled }
            .onKeyPress(.return) { if let highlighted { choose(highlighted); return .handled }; return .ignored }
            .onExitCommand { expanded = false }
        }
    }
}

/// Native toggle semantics with Luna-owned visible geometry. Security-sensitive
/// callers retain their existing bindings and fresh-event validation.
struct LunaCheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 8) {
                Color.clear.frame(width: 20, height: 20)
                    .lunaSurface(Circle(), configuration.isOn ? Palette.action : Palette.nested,
                                 depth: configuration.isOn ? .action : .recessed)
                    .overlay {
                        if configuration.isOn {
                            LunaPixelIcon(name: "checkmark").frame(width: 10, height: 10)
                                .foregroundStyle(Palette.actionInk)
                        }
                    }
                configuration.label
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(LunaPressStyle())
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}
