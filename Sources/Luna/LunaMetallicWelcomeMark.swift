import AppKit
import SwiftUI
import WebKit

/// The supplied MetallicPaint WebGL2 renderer, hosted locally only while
/// the welcome page is visible. No remote scripts or browser profile data.
struct LunaMetallicWelcomeMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if !reduced, let url = Bundle.main.url(forResource: "metallic-luna", withExtension: "html", subdirectory: "Welcome"),
           let html = try? String(contentsOf: url, encoding: .utf8) {
            Surface(html: html, dark: scheme == .dark)
        } else {
            Logomark()
                .fill(Palette.agentActivity, style: FillStyle(eoFill: true))
                .aspectRatio(Logomark.canvas.width / Logomark.canvas.height, contentMode: .fit)
                .frame(height: 88)
        }
    }

    private struct Surface: NSViewRepresentable {
        let html: String
        let dark: Bool
        func makeNSView(context: Context) -> WKWebView {
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            let web = WKWebView(frame: .zero, configuration: config)
            web.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            web.underPageBackgroundColor = dark ? .black : NSColor(srgbRed: 245/255, green: 248/255, blue: 247/255, alpha: 1)
            web.loadHTMLString(html, baseURL: nil)
            return web
        }
        func updateNSView(_ web: WKWebView, context: Context) {
            web.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            web.underPageBackgroundColor = dark ? .black : NSColor(srgbRed: 245/255, green: 248/255, blue: 247/255, alpha: 1)
        }
        static func dismantleNSView(_ web: WKWebView, coordinator: ()) {
            web.stopLoading()
            web.loadHTMLString("", baseURL: nil)
        }
    }
}
