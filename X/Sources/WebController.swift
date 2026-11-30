import AppKit
import WebKit

/// Owns the live WKWebView for one window and the native back/forward buttons.
final class WebController: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var pageTitle = "X"

    private weak var webView: WKWebView?

    func attach(_ webView: WKWebView) {
        self.webView = webView
    }

    func load(_ url: URL) {
        webView?.load(URLRequest(url: url))
    }

    func goBack() { webView?.goBack() }
    func goForward() { webView?.goForward() }
    func reload() { webView?.reload() }

    /// The profile link only exists once X has rendered the signed-in account.
    func revealProfile() {
        let script = """
        (function() {
            var link = document.querySelector('a[data-testid="AppTabBar_Profile_Link"]');
            return link ? link.href : null;
        })();
        """
        webView?.evaluateJavaScript(script) { [weak self] result, _ in
            let fallback = URL(string: "https://x.com/settings/profile")!
            let url = (result as? String).flatMap(URL.init(string:)) ?? fallback
            DispatchQueue.main.async {
                self?.webView?.load(URLRequest(url: url))
            }
        }
    }

    func syncNavigationState() {
        guard let webView else { return }
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        isLoading = webView.isLoading
        if let title = webView.title, !title.isEmpty {
            pageTitle = title
        }
    }
}
