import SwiftUI
import AppKit

/// The preview uses the actual renderer, not approximated SF Symbols.
private struct AgentCursorPreview: NSViewRepresentable {
    let mode: AgentPointerMode
    let style: AgentCursorStyle
    let glow: AgentCursorGlow

    func makeNSView(context: Context) -> AgentCursorGlyph {
        AgentCursorGlyph(frame: NSRect(x: 0, y: 0, width: AgentCursorGlyph.side, height: AgentCursorGlyph.side))
    }

    func updateNSView(_ view: AgentCursorGlyph, context: Context) {
        view.mode = mode
        view.style = style
        view.glow = glow
    }
}

struct AgentCursorAppearanceControls: View {
    @ObservedObject var prefs: Preferences

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Show agent cursor")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.ink)
                Spacer()
                Switch(on: $prefs.agentCursorVisible)
                    .accessibilityLabel("Show agent cursor")
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("Style")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.ink)
                    Spacer()
                    LunaChoice(selection: $prefs.agentCursorStyle, options: AgentCursorStyle.allCases.map { ($0, $0.title) })
                    .accessibilityLabel("Agent cursor style")
                    .accessibilityValue(prefs.agentCursorStyle.title)
                }

                // Four compact previews, no icon tile around each glyph.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) {
                        ForEach(AgentPointerMode.allCases, id: \.self) { mode in preview(mode) }
                    }
                    VStack(spacing: 8) {
                        HStack(spacing: 4) { preview(.arrow); preview(.hand) }
                        HStack(spacing: 4) { preview(.grab); preview(.grabbing) }
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(Palette.control, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                HStack(spacing: 8) {
                    Text("Glow")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.ink)
                    Spacer(minLength: 4)
                    HStack(spacing: 2) {
                        ForEach(AgentCursorGlow.allCases, id: \.self) { value in
                            GlowChoice(value: value, selected: value == prefs.agentCursorGlow) {
                                prefs.agentCursorGlow = value
                            }
                        }
                    }
                    .padding(3)
                    .lunaSurface(Capsule(), Palette.control, depth: .recessed)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Agent cursor glow")
                }
            }
            .disabled(!prefs.agentCursorVisible)
            .opacity(prefs.agentCursorVisible ? 1 : 0.4)
        }
        .padding(.vertical, 4)
    }

    private func preview(_ mode: AgentPointerMode) -> some View {
        VStack(spacing: 0) {
            AgentCursorPreview(mode: mode, style: prefs.agentCursorStyle, glow: prefs.agentCursorGlow)
                .frame(width: AgentCursorGlyph.side, height: AgentCursorGlyph.side)
                .accessibilityHidden(true)
            Text(mode.title)
                .font(.system(size: 11))
                .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private struct GlowChoice: View {
        let value: AgentCursorGlow
        let selected: Bool
        let action: () -> Void
        @State private var hover = false

        var body: some View {
            Button(action: action) {
                Text(value.title)
                    .font(.system(size: 12, weight: selected ? .medium : .regular))
                    .foregroundStyle(selected ? Color.white : Palette.ink)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 27)
                    .lunaSurface(Capsule(), selected ? LunaAccent.blue : (hover ? Palette.wash : .clear), depth: .recessed)
                    .contentShape(Capsule())
            }
            .buttonStyle(LunaPressStyle())
            .accessibilityAddTraits(selected ? .isSelected : [])
            .onHover { hover = $0 }
            .animation(Motion.quick, value: hover)
        }
    }
}
