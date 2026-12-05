import AppKit
import WebKit

/// A session's browser model. No Browser, Spaces, personal history, extension
/// configuration or personal website data store is involved in its creation.
@MainActor
final class AgentWorkspace: NSObject, WKNavigationDelegate, WKUIDelegate {
    static let pageLimit = 64
    let store: WKWebsiteDataStore

    init(profile: UUID? = nil) {
        store = profile.map { WKWebsiteDataStore(forIdentifier: $0) } ?? WKWebsiteDataStore.nonPersistent()
        super.init()
    }
    private let pool = WKProcessPool()
    let room = PageRoom()
    private(set) var tabs: [Tab] = []
    private var ended = false
    let downloads = AgentDownloads()
    let uploads = AgentUploads()

    var ids: Set<Tab.ID> { Set(tabs.map(\.id)) }

    private func configuration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = store
        configuration.processPool = pool
        configuration.applicationNameForUserAgent = Web.userAgentName
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.mediaTypesRequiringUserActionForPlayback = .all
        configuration.preferences.isElementFullscreenEnabled = false
        return configuration
    }

    func open(_ url: URL) throws -> Tab {
        guard AgentRules.address(url.absoluteString) != nil else {
            throw AgentRefusal(code: "refused_address", message: "Only HTTP and HTTPS addresses")
        }
        guard !ended, tabs.count < Self.pageLimit else {
            throw AgentRefusal(code: "page_limit", message: "Close an agent tab before opening another")
        }
        let tab = make(configuration())
        tab.go(to: url)
        return tab
    }

    private func make(_ configuration: WKWebViewConfiguration) -> Tab {
        let tab = Tab(bench: true, configuration: configuration)
        tab.agent = true
        tab.delegate = self
        tabs.append(tab)
        room.house(tab)
        return tab
    }

    func contains(_ tab: Tab) -> Bool { tabs.contains { $0 === tab } }
    func find(_ id: Tab.ID) -> Tab? { tabs.first { $0.id == id } }
    private func find(_ web: WKWebView) -> Tab? { tabs.first { $0.built === web } }

    func close(_ tab: Tab) {
        guard contains(tab) else { return }
        tabs.removeAll { $0 === tab }
        tab.close()
    }

    func stop() {
        ended = true
        let pages = tabs
        tabs.removeAll()
        for tab in pages { tab.close() }
        downloads.stop()
        uploads.stop()
        room.dispose()
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard !ended, find(webView) != nil, let url = action.request.url,
              AgentRules.mayLoad(url) else {
            decisionHandler(.cancel); return
        }
        decisionHandler(action.shouldPerformDownload ? .download : .allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard !ended, find(webView) != nil, let url = response.response.url,
              AgentRules.mayLoad(url) else {
            decisionHandler(.cancel); return
        }
        let attachment = (response.response as? HTTPURLResponse)?
            .value(forHTTPHeaderField: "Content-Disposition")?
            .lowercased().hasPrefix("attachment") == true
        decisionHandler(attachment || !response.canShowMIMEType ? .download : .allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard !ended, tabs.count < Self.pageLimit, let opener = find(webView),
              let url = action.request.url, AgentRules.mayLoad(url),
              configuration.websiteDataStore === store else { return nil }
        // WebKit requires its supplied configuration to preserve window.opener.
        configuration.userContentController = WKUserContentController()
        let tab = make(configuration)
        tab.opener = opener.id
        if url.absoluteString != "about:blank" { tab.setAddressOptimistically(url) }
        return tab.web
    }

    func webViewDidClose(_ webView: WKWebView) {
        guard let tab = find(webView), tab.opener != nil else { return }
        close(tab)
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        find(webView)?.didCommit()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        (webView as? PageView)?.showFirstFrame()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failed(webView, error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failed(webView, error)
    }

    private func failed(_ webView: WKWebView, _ error: Error) {
        guard let tab = find(webView), (error as NSError).code != NSURLErrorCancelled else { return }
        tab.failure = "Navigation failed (\((error as NSError).code))"
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        find(webView)?.failure = "Agent page process terminated"
    }

    // Explicitly deny permissions and dialogs. Never ask in the human window.
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(.deny)
    }

    // Luna's existing WebKit SPI bridges. A missing delegate must not cause
    // a system permission prompt to appear in the user's browsing session.
    @objc(_webView:requestGeolocationPermissionForOrigin:initiatedByFrame:decisionHandler:)
    func askedForLocation(_ webView: WKWebView, origin: WKSecurityOrigin, frame: WKFrameInfo,
                          decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(.deny)
    }

    @objc(_webView:requestDisplayCapturePermissionForOrigin:initiatedByFrame:withSystemAudio:decisionHandler:)
    func askedToShareScreen(_ webView: WKWebView, origin: WKSecurityOrigin, frame: WKFrameInfo,
                            systemAudio: Bool, decisionHandler: @escaping (Int) -> Void) {
        decisionHandler(0)
    }

    @objc(_webView:requestNotificationPermissionForSecurityOrigin:decisionHandler:)
    func askedForNotifications(_ webView: WKWebView, origin: WKSecurityOrigin,
                               decisionHandler: @escaping (Bool) -> Void) {
        decisionHandler(false)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        guard !ended, find(webView) != nil else { download.cancel { _ in }; return }
        downloads.begin(download)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        guard !ended, find(webView) != nil else { download.cancel { _ in }; return }
        downloads.begin(download)
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        guard !ended, let tab = find(webView), frame.isMainFrame else {
            completionHandler(nil); return
        }
        completionHandler(uploads.take(for: tab.id).map { [$0] })
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        completionHandler(false)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        completionHandler(nil)
    }

    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge,
                 completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust {
            completionHandler(.performDefaultHandling, nil)
        } else {
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}

/// Authority to access one exact personal document, never all tabs. The
/// monotonic clock prevents wall-clock changes extending a lease.
struct AgentTabLease: Equatable {
    enum Mode: String { case observe, control }
    let tabID: UUID
    let generation: UInt64
    let viewID: ObjectIdentifier
    let mode: Mode
    let expiresAt: TimeInterval

    func permits(tabID: UUID, generation: UInt64, viewID: ObjectIdentifier,
                 now: TimeInterval, driving: Bool) -> Bool {
        self.tabID == tabID && self.generation == generation && self.viewID == viewID
            && now < expiresAt && (!driving || mode == .control)
    }
}
