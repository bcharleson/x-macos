import WebKit

/// Hides x.com's own left navigation so the native sidebar is the only one.
enum SiteChrome {
    static func userScript(hidesSiteSidebar: Bool) -> WKUserScript {
        let css = hidesSiteSidebar ? hiddenSidebarCSS : ""
        let source = """
        (function() {
            var css = \(jsString(css));
            function apply() {
                var existing = document.getElementById('x-macos-chrome');
                if (!css) {
                    if (existing) existing.remove();
                    return;
                }
                if (!existing) {
                    existing = document.createElement('style');
                    existing.id = 'x-macos-chrome';
                    (document.head || document.documentElement).appendChild(existing);
                }
                existing.textContent = css;
            }
            apply();
            document.addEventListener('DOMContentLoaded', apply);
        })();
        """
        return WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    private static let hiddenSidebarCSS = """
    [data-testid="sidebarColumn"] { display: none !important; }
    [data-testid="BottomBar"] { display: none !important; }
    """

    private static func jsString(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return "\"\(escaped)\""
    }
}
