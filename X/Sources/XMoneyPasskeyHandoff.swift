import AppKit
import Foundation
import WebKit

/// WebAuthn for money.x.com cannot run inside a normal WKWebView.
/// Safari is where iCloud Keychain and Touch ID present the passkey sheet.
/// Open the Money entry page, not /i/money/verify. That route expects a ceremony
/// that is already in flight and otherwise renders blank.
enum XMoneyPasskeyHandoff {
    static let moneyAppURL = URL(string: "https://x.com/i/money")!
    static let messageHandlerName = "xMoneyPasskey"

    static func isMoneyURL(_ url: URL) -> Bool {
        let host = url.host?.lowercased() ?? ""
        if host == "money.x.com" || host.hasSuffix(".money.x.com") {
            return true
        }
        let path = url.path.lowercased()
        let isXHost = host == "x.com" || host == "www.x.com" || host == "twitter.com" || host == "www.twitter.com"
        guard isXHost else { return false }
        return path.contains("/i/money") || path == "/money" || path.hasPrefix("/money/")
    }

    @discardableResult
    static func openMoneyInSafari() -> Bool {
        let safariCandidates = [
            "/Applications/Safari.app",
            "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        ]
        for path in safariCandidates where FileManager.default.fileExists(atPath: path) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.open(
                [moneyAppURL],
                withApplicationAt: URL(fileURLWithPath: path),
                configuration: config
            ) { _, error in
                if error != nil {
                    NSWorkspace.shared.open(moneyAppURL)
                }
            }
            return true
        }
        NSWorkspace.shared.open(moneyAppURL)
        return false
    }

    static let authFailedProbeScript = """
    (function() {
        function textOf(root) {
            if (!root) return '';
            try { return root.innerText || root.textContent || ''; } catch (e) { return ''; }
        }
        var text = textOf(document.documentElement) + '\\n' + textOf(document.body);
        var needsPasskey = text.indexOf('Authentication failed') !== -1
            || text.indexOf("I can't access my credential") !== -1
            || text.indexOf('use an option to recover your access') !== -1
            || text.indexOf('Authenticate with your credential') !== -1
            || text.indexOf('This is to ensure the safety of your account') !== -1;
        if (!needsPasskey) return false;
        var nodes = document.querySelectorAll('button, a, div[role="button"], span[role="button"]');
        for (var i = 0; i < nodes.length; i++) {
            var el = nodes[i];
            var t = ((el.innerText || el.textContent || '') + '').replace(/\\s+/g, ' ').trim();
            if ((t !== 'Try again' && t !== 'Continue') || el.__xMacPasskeyBound) continue;
            el.__xMacPasskeyBound = true;
            el.addEventListener('click', function(ev) {
                ev.preventDefault();
                ev.stopPropagation();
                try { window.webkit.messageHandlers.xMoneyPasskey.postMessage({ type: 'tryAgain' }); }
                catch (e) {}
            }, true);
        }
        return true;
    })();
    """

    static let detectionScriptSource = """
    (function() {
        if (window.__xMacMoneyPasskeyHooked) return;
        window.__xMacMoneyPasskeyHooked = true;
        function notify(type) {
            try { window.webkit.messageHandlers.xMoneyPasskey.postMessage({ type: type }); } catch (e) {}
        }
        var last = false;
        function check() {
            var text = '';
            try { text = (document.documentElement && document.documentElement.innerText) || ''; } catch (e) {}
            var needs = text.indexOf('Authentication failed') !== -1
                || text.indexOf('Authenticate with your credential') !== -1
                || text.indexOf("I can't access my credential") !== -1;
            if (needs && !last) { last = true; notify('authFailed'); }
            if (!needs) last = false;
        }
        try {
            new MutationObserver(check).observe(document.documentElement, { childList: true, subtree: true, characterData: true });
        } catch (e) {}
        setInterval(check, 1000);
        check();
    })();
    """

    static var detectionUserScript: WKUserScript {
        WKUserScript(source: detectionScriptSource, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
    }
}

/// Opens X Money in Safari, then asks the app to reload Money when focus returns.
final class XMoneyPasskeyHandoffController: NSObject {
    static let shared = XMoneyPasskeyHandoffController()

    private(set) var isHandoffInProgress = false
    var onHandoffFinished: (() -> Void)?

    private var resignObserver: NSObjectProtocol?
    private var becomeActiveObserver: NSObjectProtocol?
    private var didResignDuringHandoff = false

    private override init() {
        super.init()
    }

    func start(onFinished: @escaping () -> Void) {
        cancel()
        onHandoffFinished = onFinished
        isHandoffInProgress = true
        didResignDuringHandoff = false

        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.didResignDuringHandoff = true
        }

        becomeActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleAppBecameActive()
        }

        XMoneyPasskeyHandoff.openMoneyInSafari()
    }

    func cancel() {
        removeLifecycleObservers()
        isHandoffInProgress = false
        didResignDuringHandoff = false
        onHandoffFinished = nil
    }

    private func handleAppBecameActive() {
        guard isHandoffInProgress, didResignDuringHandoff else { return }
        isHandoffInProgress = false
        didResignDuringHandoff = false
        removeLifecycleObservers()
        let callback = onHandoffFinished
        onHandoffFinished = nil
        DispatchQueue.main.async { callback?() }
    }

    private func removeLifecycleObservers() {
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
            self.resignObserver = nil
        }
        if let becomeActiveObserver {
            NotificationCenter.default.removeObserver(becomeActiveObserver)
            self.becomeActiveObserver = nil
        }
    }
}
