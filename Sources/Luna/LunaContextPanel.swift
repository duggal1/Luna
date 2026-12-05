import AppKit
import SwiftUI

// Actual browser-owned right-click panel. Native menu items can be rendered
// without losing their original targets; tab menus keep their action tree.
// Submenus expand in the same Luna-owned panel.
@MainActor
final class LunaContextPanel {
    static let shared = LunaContextPanel()
    private var panel: ContextWindow?
    private weak var previous: NSWindow?
    private var local: Any?
    private var outside: Any?
    private var generation = 0

    private final class ContextWindow: NSPanel {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { false }
    }

    func show<Content: View>(at point: NSPoint, @ViewBuilder content: () -> Content) {
        dismiss()
        generation += 1
        let ticket = generation
        previous = NSApp.keyWindow
        let window = ContextWindow(contentRect: .zero,
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .popUpMenu
        window.hidesOnDeactivate = true
        window.appearance = previous?.effectiveAppearance
        let rows = VStack(alignment: .leading, spacing: 3) { content() }
            .buttonStyle(LunaMenuRowStyle(dismiss: { [weak self] in
                // The native Button action must run before its hosting view is removed.
                DispatchQueue.main.async {
                    guard self?.generation == ticket else { return }
                    self?.dismiss()
                }
            }))
            .frame(width: 244, alignment: .leading)
        let measure = NSHostingView(rootView: rows.fixedSize(horizontal: false, vertical: true))
        let size = measure.fittingSize
        let visible = (NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main)?.visibleFrame
            ?? NSRect(x: point.x - 260, y: point.y - 500, width: 520, height: 700)
        let height = min(max(60, size.height + 16), max(60, min(520, visible.height - 16)))
        let root = ScrollView {
            rows.padding(8)
        }
        .frame(width: 260, height: height)
        .lunaSurface(RoundedRectangle(cornerRadius: 20), Palette.raised.opacity(0.55))
        .background { LunaFrost(strong: true).clipShape(RoundedRectangle(cornerRadius: 20)) }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        let hosting = NSHostingView(rootView: root)
        window.contentView = hosting
        let x = min(max(point.x, visible.minX + 4), visible.maxX - 264)
        let y = min(max(point.y - height, visible.minY + 4), visible.maxY - height - 4)
        window.setFrame(NSRect(x: x, y: y, width: 260, height: height), display: true)
        panel = window
        window.makeKeyAndOrderFront(nil)
        local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self, weak window] event in
            guard let self else { return event }
            if event.type == .keyDown && event.keyCode == 53 {
                self.dismiss()
                return nil
            }
            // A platform submenu may be another popup window, so leave it
            // alone. A click into the originating browser dismisses the panel.
            if event.type != .keyDown, event.window !== window,
               event.window === self.previous {
                self.dismiss()
            }
            return event
        }
        outside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            DispatchQueue.main.async { self?.dismiss(restore: false) }
        }
    }

    func show(menu: NSMenu, at point: NSPoint) {
        show(at: point) { LunaNativeMenuRows(menu: menu) }
    }

    func dismiss(restore: Bool = true) {
        if let local { NSEvent.removeMonitor(local) }
        if let outside { NSEvent.removeMonitor(outside) }
        local = nil
        outside = nil
        let wasKey = panel?.isKeyWindow == true
        panel?.orderOut(nil)
        panel = nil
        if restore && wasKey { previous?.makeKey() }
        previous = nil
    }
}

private struct LunaNativeMenuRows: View {
    let menu: NSMenu
    var body: some View {
        ForEach(Array(menu.items.enumerated()), id: \.offset) { _, item in
            if item.isSeparatorItem {
                Color.clear.frame(height: 4)
            } else if let submenu = item.submenu {
                LunaSubmenuRow(item: item, submenu: submenu)
            } else {
                Button {
                    if let action = item.action { NSApp.sendAction(action, to: item.target, from: item) }
                    LunaContextPanel.shared.dismiss()
                } label: {
                    HStack {
                        if let image = item.image { Image(nsImage: image).resizable().frame(width: 14, height: 14) }
                        Text(item.title).lineLimit(1)
                        Spacer()
                        if item.state == .on {
                            LunaPixelIcon(name: "checkmark").frame(width: 10, height: 10).foregroundStyle(LunaAccent.blue)
                        }
                        if !item.keyEquivalent.isEmpty {
                            Text(item.keyEquivalent).font(.system(size: 11).monospacedDigit()).foregroundStyle(Palette.muted)
                        }
                    }
                }
                .disabled(!item.isEnabled)
            }
        }
    }
}

/// The parent row must not inherit the leaf action's dismiss-on-click style.
private struct LunaSubmenuRow: View {
    let item: NSMenuItem
    let submenu: NSMenu
    @State private var expanded = false
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button { expanded.toggle() } label: {
                HStack {
                    Text(item.title).lineLimit(1)
                    Spacer(minLength: 8)
                    LunaPixelIcon(name: expanded ? "chevron.down" : "chevron.right")
                        .frame(width: 9, height: 9)
                }
                .font(.system(size: 13))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .lunaSurface(Capsule(), expanded ? Palette.nested : Color.clear, depth: .recessed)
                .contentShape(Capsule())
            }
            .buttonStyle(LunaPressStyle())
            .disabled(!item.isEnabled)
            .accessibilityValue(expanded ? "Expanded" : "Collapsed")
            if expanded {
                LunaNativeMenuRows(menu: submenu).padding(.leading, 12)
            }
        }
    }
}

private struct LunaMenuRowStyle: ButtonStyle {
    let dismiss: () -> Void
    func makeBody(configuration: Configuration) -> some View {
        LunaMenuRow(configuration: configuration, dismiss: dismiss)
    }

    private struct LunaMenuRow: View {
        let configuration: ButtonStyle.Configuration
        let dismiss: () -> Void
        @Environment(\.isEnabled) private var enabled
        @State private var hovering = false
        var body: some View {
            configuration.label
                .font(.system(size: 13))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .lunaSurface(Capsule(), hovering || configuration.isPressed ? Palette.nestedHover : Color.clear)
                .contentShape(Capsule())
                .opacity(enabled ? 1 : 0.40)
                .lunaPointer()
                .onHover { hovering = $0; if $0 && enabled { LunaSounds.hover() } }
                .simultaneousGesture(TapGesture().onEnded { if enabled { LunaSounds.press(); dismiss() } })
                .animation(Motion.quick, value: hovering)
        }
    }
}

// Only a right click is taken. Left clicks, dragging and scrolling continue
// to the original tab and page gesture handlers.
struct LunaContextCatcher<Content: View>: NSViewRepresentable {
    @ViewBuilder var content: () -> Content
    func makeNSView(context: Context) -> Catcher { Catcher() }
    func updateNSView(_ view: Catcher, context: Context) {
        view.open = { LunaContextPanel.shared.show(at: NSEvent.mouseLocation, content: content) }
    }
    final class Catcher: NSView {
        var open: (() -> Void)?
        override func hitTest(_ point: NSPoint) -> NSView? {
            guard NSApp.currentEvent?.type == .rightMouseDown else { return nil }
            return super.hitTest(point)
        }
        override func rightMouseDown(with event: NSEvent) { open?() }
    }
}


/// Sidebar submenu with the same actions as its native counterpart.
struct LunaMenuBranch<Content: View>: View {
    let title: String
    let custom: Bool
    @ViewBuilder let content: () -> Content
    @State private var expanded = false
    init(_ title: String, custom: Bool, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.custom = custom
        self.content = content
    }
    var body: some View {
        if custom {
            VStack(alignment: .leading, spacing: 2) {
                Button { withAnimation(Motion.quick) { expanded.toggle() } } label: {
                    HStack(spacing: 8) {
                        Text(title).lineLimit(1)
                        Spacer(minLength: 8)
                        LunaPixelIcon(name: expanded ? "chevron.down" : "chevron.right").frame(width: 9, height: 9)
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .lunaSurface(Capsule(), expanded ? Palette.nested : Palette.control, depth: .recessed)
                    .contentShape(Capsule())
                }
                .buttonStyle(LunaPressStyle())
                .accessibilityValue(expanded ? "Expanded" : "Collapsed")
                if expanded { VStack(alignment: .leading, spacing: 2) { content() }.padding(.leading, 10) }
            }
        } else {
            Menu(title, content: content)
        }
    }
}
