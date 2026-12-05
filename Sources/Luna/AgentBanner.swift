import SwiftUI

// What the window shows of a coding agent (AgentControl). When one
// connects, the question, rising from the foot of the window with the
// page's own questions, in the window it asked in only. Never anything over
// the page after that: while it is allowed, the tab it is working in wears
// a dot on its icon's corner (AgentMark), moving with it from tab to tab and
// gone once it is idle; Stop is on a card at the foot of the column, drawn
// as "Update ready" is — or on a pill at the far end of the strip when the
// tabs are across the top — and in File › Stop Agent, all for as long as it
// is connected, and gone with it. Not on the tab's row, where it covered
// the title.
//
// Neither the question nor its buttons take the keys: Return never allows,
// and nothing an agent sends reaches these buttons, which only a click of
// yours presses: a press through Accessibility, with no mouse event in the
// window behind it, is ignored (AgentRules.isClick). Mouse events made up by
// another process trusted with Accessibility and input are out of scope.

struct AgentBar: View {
    @ObservedObject var browser: Browser
    @ObservedObject private var agents = AgentControl.shared

    var body: some View {
        Group {
            // Which window it asked in is the session's to say, once it has
            // said hello: watched there, not here.
            if let session = agents.session {
                AgentSessionBar(session: session, browser: browser)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Motion.settle, value: agents.session?.id)
    }
}

private struct AgentSessionBar: View {
    @ObservedObject var session: AgentSession
    let browser: Browser

    var body: some View {
        if session.browser === browser, session.consent.state == .asking {
            AgentQuestion(session: session)
        }
    }
}

/// Connected, in the chrome: a card at the foot of the column, drawn as
/// "Update ready" is (`.row`), a mark there when the column is icons only
/// (`.icon`), or a pill at the far end of the strip, as the update's
/// (`.door`). Each with Stop.
struct AgentStatus: View {
    enum Style { case row, icon, door }
    @ObservedObject var browser: Browser
    let style: Style
    @ObservedObject private var agents = AgentControl.shared

    var body: some View {
        if let session = agents.session, session.browser === browser {
            AgentStatusFace(session: session, style: style, prefs: browser.prefs)
        }
    }

    /// The card's height in the column: a row's, and a line more for
    /// "Always allowed".
    static func cardHeight(row: CGFloat, auto: Bool) -> CGFloat { row + (auto ? 12 : 0) }
}

private struct AgentStatusFace: View {
    @ObservedObject var session: AgentSession
    let style: AgentStatus.Style
    @ObservedObject var prefs: Preferences
    @State private var hovering = false

    var body: some View {
        if session.consent.state == .allowed {
            switch style {
            case .icon:
                Button { AgentControl.shared.stopSession() } label: {
                    Image(systemName: "stop.circle")
                        .font(.system(size: 13))
                        .foregroundStyle(session.busy ? Palette.agentActivity : Palette.ink)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                        .background(ClickSpot { AgentControl.shared.stopButton = $0 })
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop \(session.client)")
                .accessibilityValue(session.busy ? "Working" : "Idle")
                .shortcutHelp("\(AgentWords.short(session)). Click to stop it.", "file.stopAgent")
            case .row: card
            case .door: pill
            }
        }
    }

    /// Working: the accent colour; quiet, muted.
    private var mark: some View {
        Image(systemName: session.busy ? "cursorarrow.rays" : "cursorarrow")
            .foregroundStyle(session.busy ? Palette.agentActivity : Palette.muted)
            .accessibilityLabel(session.busy ? "Working" : "Idle")
    }

    private var stop: some View {
        CardButton(title: session.personalAccess == nil ? "Stop" : "Take back", act: { AgentControl.shared.stopSession() }) {
            ClickSpot { AgentControl.shared.stopButton = $0 }
        }
        .shortcutHelp("End the agent session and revoke access.", "file.stopAgent")
    }

    private var accessControls: some View {
        Group {
            if session.personalAccess == nil {
                HStack(spacing: 4) {
                    Button {
                        AgentControl.shared.grantCurrentTab(control: false, event: NSApp.currentEvent)
                    } label: {
                        Image(systemName: "eye").frame(width: 12, height: 12)
                            .frame(width: 26, height: 26)
                            .lunaSurface(Capsule(), Palette.control, depth: .recessed)
                            .background(ClickSpot { AgentControl.shared.observeButton = $0 })
                    }
                    .buttonStyle(LunaPressStyle())
                    .help("Share the current tab, read only")
                    .accessibilityLabel("Observe current tab")
                    Button {
                        AgentControl.shared.grantCurrentTab(control: true, event: NSApp.currentEvent)
                    } label: {
                        Image(systemName: "cursorarrow").frame(width: 12, height: 12)
                            .frame(width: 26, height: 26)
                            .lunaSurface(Capsule(), Palette.control, depth: .recessed)
                            .background(ClickSpot { AgentControl.shared.takeoverButton = $0 })
                    }
                    .buttonStyle(LunaPressStyle())
                    .help("Give this agent control of your current document for up to five minutes")
                    .accessibilityLabel("Give control of current tab")
                }
            } else {
                Text(session.personalAccess?.mode == .control ? "Controlling" : "Observing")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(LunaAccent.blue)
                    .lineLimit(1)
                    .accessibilityLabel("Personal tab shared")
            }
        }
    }

    /// Let in without asking: always said, said out loud for a few seconds.
    private var always: some View {
        Text("Always allowed")
            .font(.system(size: 10, weight: session.justAdmitted ? .medium : .regular))
            .foregroundStyle(session.justAdmitted ? Palette.ink : Palette.muted)
            .lineLimit(1)
    }

    /// The column's: its name alone, short enough for the narrowest column.
    private var card: some View {
        HStack(spacing: 8) {
            // The icon goes first when the column is too narrow for both:
            // the name is what must be read whole.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    mark.font(.system(size: 12))
                    words
                }
                words
            }
            Spacer(minLength: 0)
            accessControls
            stop
        }
        .padding(.leading, 10)
        .padding(.trailing, 6)
        .frame(height: AgentStatus.cardHeight(row: prefs.sideRow, auto: session.auto))
        .frame(maxWidth: .infinity, alignment: .leading)
        .lunaSurface(RoundedRectangle(cornerRadius: 9, style: .continuous), hovering ? Palette.hover : Palette.control)
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onHover { hovering = $0 }
        .help(AgentWords.short(session) + ". Stop ends the isolated workspace and revokes access.")
        .animation(Motion.quick, value: hovering)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(session.client)
                .font(.system(size: prefs.sideTitle))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(Palette.ink)
                .accessibilityValue(session.busy ? "Working" : "Idle")
            if session.auto { always }
        }
    }

    /// The strip's: the update's pill, with Stop at its end.
    private var pill: some View {
        HStack(spacing: 4) {
            mark.font(.system(size: 10, weight: .medium))
            Text(session.client)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .foregroundStyle(Palette.ink)
                .accessibilityValue(session.busy ? "Working" : "Idle")
            if session.auto {
                Text("·").font(.system(size: 11)).foregroundStyle(Palette.muted)
                always
            }
            accessControls
            stop.padding(.leading, 2)
        }
        .padding(.leading, 8)
        .padding(.trailing, 2)
        .padding(.vertical, 2)
        .lunaSurface(Capsule(), hovering ? Palette.hover : Palette.control, depth: .recessed)
        .contentShape(Capsule())
        .fixedSize()
        .onHover { hovering = $0 }
        .help(AgentWords.short(session) + ". Stop ends the isolated workspace and revokes access.")
        .animation(Motion.quick, value: hovering)
    }
}

/// On the icon's corner of an agent's tab, the row's layout never changing
/// for it: while the agent works there, a small dot in the accent colour;
/// otherwise, for as long as the tab is open, a fainter hollow ring, so a
/// tab an agent opened is always told from yours. Each ringed with the row's
/// ground so it reads on any icon.
struct AgentMark: View {
    @ObservedObject var tab: Tab

    var body: some View {
        if tab.agentWorking {
            Circle()
                .fill(Palette.agentActivity)
                .frame(width: 6, height: 6)
                .padding(1.5)
                .background(Circle().fill(Palette.ground))
                .offset(x: 3, y: 3)
                .allowsHitTesting(false)
                .help("A coding agent is working in this tab")
                .transition(.opacity)
        } else if tab.agent {
            Circle()
                .strokeBorder(Palette.muted, lineWidth: 1)
                .frame(width: 5.5, height: 5.5)
                .padding(1.5)
                .background(Circle().fill(Palette.ground))
                .offset(x: 3, y: 3)
                .allowsHitTesting(false)
                .help("Opened by a coding agent")
        }
    }
}

/// File › Stop Agent: there while one is connected.
struct StopAgentMenuItem: View {
    @ObservedObject private var agents = AgentControl.shared

    var body: some View {
        Button(agents.shownIn == nil ? "Stop Agent" : "Stop \(agents.session?.client ?? "Agent")") {
            AgentControl.shared.stopSession()
        }
        .shortcut("file.stopAgent")
        .disabled(agents.shownIn == nil)
    }
}

/// What the line says.
enum AgentWords {
    @MainActor
    static func line(_ session: AgentSession) -> String {
        session.personalAccess != nil ? "\(session.client) · Shared tab" : (session.busy ? "\(session.client) · Background" : "\(session.client) · Idle")
    }

    /// Said for a few seconds once let in without asking.
    @MainActor
    static func admitted(_ session: AgentSession) -> String {
        "\(session.client) let in automatically"
    }

    /// In the strip, where there is room for one short line.
    @MainActor
    static func short(_ session: AgentSession) -> String {
        session.auto ? "\(line(session)) · Allowed automatically" : line(session)
    }
}

/// "Claude Code wants to use Luna", Allow or Don't Allow.
private struct AgentQuestion: View {
    @ObservedObject var session: AgentSession

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "cursorarrow.rays")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Palette.agentActivity)
                    .frame(width: 34, height: 34)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text("“\(session.client)” wants to use Luna")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Palette.ink)
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            // Ticked only by a fresh click on it, as Allow is pressed.
            Toggle("Share current tab (read only)", isOn: Binding(
                get: { session.wantsTabs },
                set: { _ in AgentControl.shared.toggleTabs(event: NSApp.currentEvent) }))
                .toggleStyle(LunaCheckboxStyle())
                .background(ClickSpot { AgentControl.shared.tabsBox = $0 })
                .font(.system(size: 12))
                .foregroundStyle(Palette.ink)
                .padding(.leading, 46)
            if session.canUseSavedProfile {
                Toggle("Reuse saved agent profile", isOn: Binding(
                    get: { session.wantsSavedProfile },
                    set: { _ in AgentControl.shared.toggleSavedProfile(event: NSApp.currentEvent) }))
                    .toggleStyle(LunaCheckboxStyle())
                    .background(ClickSpot { AgentControl.shared.profileBox = $0 })
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.ink)
                    .padding(.leading, 46)
                    .help("Allow this connection to use the saved profile for the displayed client name. Cookies are separate from personal browsing. Approval is required each time.")
            }
            // Offered only for a program its signature names (AgentTrust);
            // otherwise, why not.
            if let why = session.noAlways {
                Text("Can't be remembered: \(why).")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 46)
            } else {
                Toggle("Always allow \(session.client)", isOn: Binding(
                    get: { session.wantsAlways },
                    set: { _ in AgentControl.shared.toggleAlways(event: NSApp.currentEvent) }))
                    .toggleStyle(LunaCheckboxStyle())
                    .background(ClickSpot { AgentControl.shared.alwaysBox = $0 })
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.ink)
                    .padding(.leading, 46)
                    .help(alwaysHelp)
            }
            HStack(spacing: 12) {
                Spacer(minLength: 8)
                Button { AgentControl.shared.answer(allow: false, event: NSApp.currentEvent) } label: {
                    Text("Don't Allow")
                        .padding(.horizontal, 14)
                        .frame(minHeight: 32)
                        .lunaSurface(Capsule(), Palette.control, depth: .recessed)
                        .contentShape(Capsule())
                        .background(ClickSpot { AgentControl.shared.refuseButton = $0 })
                }
                Button { AgentControl.shared.answer(allow: true, event: NSApp.currentEvent) } label: {
                    Text("Allow")
                        .foregroundStyle(Palette.actionInk)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 32)
                        .lunaSurface(Capsule(), Palette.action, depth: .action)
                        .contentShape(Capsule())
                        .background(ClickSpot { AgentControl.shared.allowButton = $0 })
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(Palette.ink)
            .buttonStyle(LunaPressStyle())
        }
        .frame(maxWidth: 420, alignment: .leading)
        .padding(20)
        .lunaSurface(RoundedRectangle(cornerRadius: 28, style: .continuous), Palette.raised)
        .overlay { LiveContrastEdge(radius: 28) }
        .padding(.horizontal, 16)
    }

    private var alwaysHelp: String {
        guard let launcher = session.launcher else { return "" }
        return "Next time, if it is started by \(launcher.name), signed by \(launcher.who), and calls itself “\(session.client)”, "
            + "it is let in without asking, for 30 days at most and 7 after it was last used, seeing only its own tabs. "
            + "Stop shows as ever, and stopping it asks again next time. Forget it in Settings › About › Developer."
    }

    /// The name is the program's own word for itself; this is macOS's.
    private var detail: String {
        let from = session.program.isEmpty ? "" : "From \(session.program) on this Mac. "
        return from + "It works in an isolated background workspace until you stop it. "
            + "Your current tab stays private unless you share it."
    }
}

/// An AppKit view the size of the control it sits behind, so a click can be
/// checked to have landed on that control (AgentRules.isClick). It takes no
/// clicks itself.
private struct ClickSpot: NSViewRepresentable {
    let made: (NSView) -> Void

    final class Spot: NSView {
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }

    func makeNSView(context: Context) -> NSView {
        let view = Spot()
        made(view)
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
