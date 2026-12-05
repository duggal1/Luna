import SwiftUI

enum SidebarChrome: String, CaseIterable, Identifiable {
    case existing, hover, fixed
    var id: String { rawValue }
    var title: String {
        switch self {
        case .existing: return "Existing"
        case .hover: return "On hover"
        case .fixed: return "Always visible"
        }
    }
}

/// Pointer state stays here; reveal does not resize the page.
struct SidebarHoverToolbar: View {
    @ObservedObject var browser: Browser
    @ObservedObject var prefs: Preferences
    @State private var hovering = false
    @State private var kept = false
    @State private var hideTask: Task<Void, Never>?
    @FocusState private var triggerFocused: Bool
    private var visible: Bool { hovering || kept || browser.editingInline || triggerFocused }

    var body: some View {
        VStack(spacing: 0) {
            if visible {
                Toolbar(browser: browser, prefs: prefs, air: 8, customChrome: true, keepOpen: $kept)
                    .padding(.horizontal, 8)
                    .padding(.top, 4)
                    .transition(.opacity)
            } else {
                Button { kept = true } label: {
                    Capsule().fill(Palette.muted.opacity(0.48))
                        .frame(width: 28, height: 3)
                        .frame(maxWidth: .infinity)
                        .frame(height: 12)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Show navigation bar")
                .help("Show navigation bar")
            }
        }
        .focusable()
        .focused($triggerFocused)
        .onHover { inside in
            hideTask?.cancel()
            if inside {
                hovering = true
            } else {
                hideTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(120))
                    guard !Task.isCancelled else { return }
                    hovering = false
                }
            }
        }
        .onDisappear { hideTask?.cancel() }
        .animation(Motion.quick, value: visible)
        .onExitCommand {
            if !browser.editingInline { kept = false; triggerFocused = false }
        }
        .accessibilityElement(children: .contain)
    }
}
