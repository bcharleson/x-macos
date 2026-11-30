import AppKit
import SwiftUI
import WebKit

/// WKWebView that lets Shift-number characters such as @ reach the page.
final class SilentWebView: WKWebView {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == .shift { return false }
        return super.performKeyEquivalent(with: event)
    }
}

struct XWebView: NSViewRepresentable {
    @ObservedObject var controller: WebController
    var request: NavigationRequest
    var hidesSiteSidebar: Bool
    var onMoneyPrompt: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller, onMoneyPrompt: onMoneyPrompt)
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = preferences

        let content = configuration.userContentController
        content.addUserScript(SiteChrome.userScript(hidesSiteSidebar: hidesSiteSidebar))
        content.addUserScript(XMoneyPasskeyHandoff.detectionUserScript)
        content.add(context.coordinator, name: XMoneyPasskeyHandoff.messageHandlerName)

        let webView = SilentWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.allowsMagnification = true
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.underPageBackgroundColor = .windowBackgroundColor
        // A desktop Safari UA lets X and Google sign-in treat this as a browser window.
        webView.customUserAgent = Self.desktopUserAgent
        context.coordinator.attach(webView)
        context.coordinator.hidesSiteSidebar = hidesSiteSidebar
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.onMoneyPrompt = onMoneyPrompt
        context.coordinator.applyChromeIfNeeded(hidesSiteSidebar: hidesSiteSidebar, webView: webView)
        guard context.coordinator.lastToken != request.token else { return }
        context.coordinator.lastToken = request.token
        if request.destination == .profile {
            controller.revealProfile()
        } else if let url = request.url {
            webView.load(URLRequest(url: url))
        }
    }

    static func dismantleNSView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(
            forName: XMoneyPasskeyHandoff.messageHandlerName
        )
        coordinator.invalidate()
    }

    private static let desktopUserAgent = """
    Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15
    """
}

final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKDownloadDelegate {
    let controller: WebController
    var onMoneyPrompt: (Bool) -> Void
    var lastToken = -1
    var hidesSiteSidebar = true

    private var moneyPoll: Timer?
    private weak var webView: WKWebView?

    init(controller: WebController, onMoneyPrompt: @escaping (Bool) -> Void) {
        self.controller = controller
        self.onMoneyPrompt = onMoneyPrompt
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        controller.attach(webView)
    }

    func invalidate() {
        moneyPoll?.invalidate()
        moneyPoll = nil
    }

    func applyChromeIfNeeded(hidesSiteSidebar: Bool, webView: WKWebView) {
        guard hidesSiteSidebar != self.hidesSiteSidebar else { return }
        self.hidesSiteSidebar = hidesSiteSidebar
        let content = webView.configuration.userContentController
        content.removeAllUserScripts()
        content.addUserScript(SiteChrome.userScript(hidesSiteSidebar: hidesSiteSidebar))
        content.addUserScript(XMoneyPasskeyHandoff.detectionUserScript)
        webView.reload()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        let kind: LinkPolicy.Kind = navigationAction.navigationType == .linkActivated ? .linkActivated : .other
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
        switch LinkPolicy.decision(url: url, isMainFrame: isMainFrame, kind: kind) {
        case .loadInApp:
            decisionHandler(.allow)
        case .openExternally:
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = suggestedFilename
        panel.canCreateDirectories = true
        panel.begin { result in
            completionHandler(result == .OK ? panel.url : nil)
        }
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil, let url = navigationAction.request.url else { return nil }
        if LinkPolicy.isAllowed(url) {
            webView.load(URLRequest(url: url))
        } else {
            NSWorkspace.shared.open(url)
        }
        return nil
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        DispatchQueue.main.async { self.controller.syncNavigationState() }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.async { self.controller.syncNavigationState() }
        probeMoneyIfNeeded(webView)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async { self.controller.isLoading = false }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        DispatchQueue.main.async { self.controller.isLoading = false }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == XMoneyPasskeyHandoff.messageHandlerName else { return }
        let type = (message.body as? [String: Any])?["type"] as? String
        DispatchQueue.main.async {
            self.onMoneyPrompt(true)
            if type == "tryAgain" {
                AppModel.shared.continueMoneyInSafari()
            }
        }
    }

    private func probeMoneyIfNeeded(_ webView: WKWebView) {
        guard let url = webView.url, XMoneyPasskeyHandoff.isMoneyURL(url) else {
            moneyPoll?.invalidate()
            moneyPoll = nil
            return
        }
        webView.evaluateJavaScript(XMoneyPasskeyHandoff.authFailedProbeScript) { [weak self] result, _ in
            guard let self, (result as? Bool) == true else { return }
            DispatchQueue.main.async { self.onMoneyPrompt(true) }
        }
        guard moneyPoll == nil else { return }
        moneyPoll = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            guard let self, let webView = self.webView, let url = webView.url, XMoneyPasskeyHandoff.isMoneyURL(url) else {
                timer.invalidate()
                self?.moneyPoll = nil
                return
            }
            webView.evaluateJavaScript(XMoneyPasskeyHandoff.authFailedProbeScript, completionHandler: nil)
        }
    }
}
