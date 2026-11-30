import Foundation

/// Decides which navigations stay in the app and which open in the browser.
enum LinkPolicy {
    enum Kind {
        case linkActivated
        case other
    }

    enum Decision: Equatable {
        case loadInApp
        case openExternally
    }

    static func decision(url: URL, isMainFrame: Bool, kind: Kind) -> Decision {
        guard isMainFrame else { return .loadInApp }
        if isAllowed(url) { return .loadInApp }
        if kind == .linkActivated { return .openExternally }
        return .loadInApp
    }

    static func isAllowed(_ url: URL) -> Bool {
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "about" || scheme == "blob" || scheme == "data" || scheme == "javascript" {
            return true
        }
        guard scheme == "http" || scheme == "https" else { return false }
        let host = url.host?.lowercased() ?? ""
        return allowedDomains.contains { host == $0 || host.hasSuffix(".\($0)") }
    }

    /// X, legacy Twitter, short links, media, and the login providers X redirects through.
    private static let allowedDomains = [
        "x.com",
        "twitter.com",
        "t.co",
        "twimg.com",
        "x.ai",
        "google.com",
        "apple.com",
        "icloud.com"
    ]
}
