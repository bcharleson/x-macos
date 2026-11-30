import Foundation

/// Sidebar destinations. The page itself is x.com; this list is the native chrome.
enum Destination: String, CaseIterable, Identifiable, Hashable {
    case home
    case explore
    case notifications
    case messages
    case bookmarks
    case lists
    case communities
    case profile
    case money
    case search

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .explore: return "Explore"
        case .notifications: return "Notifications"
        case .messages: return "Messages"
        case .bookmarks: return "Bookmarks"
        case .lists: return "Lists"
        case .communities: return "Communities"
        case .profile: return "Profile"
        case .money: return "Money"
        case .search: return "Search"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house"
        case .explore: return "magnifyingglass"
        case .notifications: return "bell"
        case .messages: return "envelope"
        case .bookmarks: return "bookmark"
        case .lists: return "list.bullet"
        case .communities: return "person.2"
        case .profile: return "person.crop.circle"
        case .money: return "creditcard"
        case .search: return "magnifyingglass"
        }
    }

    /// Keyboard shortcut shown in the Go menu. Search is the toolbar field.
    var shortcut: String? {
        switch self {
        case .home: return "1"
        case .explore: return "2"
        case .notifications: return "3"
        case .messages: return "4"
        case .bookmarks: return "5"
        case .lists: return "6"
        case .communities: return "7"
        case .profile: return "8"
        case .money: return "9"
        case .search: return nil
        }
    }

    var showsInSidebar: Bool { self != .search }

    /// Profile has no stable URL until the signed-in account is known.
    var url: URL? {
        switch self {
        case .home: return URL(string: "https://x.com/home")
        case .explore: return URL(string: "https://x.com/explore")
        case .notifications: return URL(string: "https://x.com/notifications")
        case .messages: return URL(string: "https://x.com/messages")
        case .bookmarks: return URL(string: "https://x.com/i/bookmarks")
        case .lists: return URL(string: "https://x.com/lists")
        case .communities: return URL(string: "https://x.com/i/communities")
        case .profile: return nil
        case .money: return URL(string: "https://x.com/i/money")
        case .search: return nil
        }
    }

    static func searchURL(query: String) -> URL? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var components = URLComponents(string: "https://x.com/search")
        components?.queryItems = [
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "src", value: "typed_query")
        ]
        return components?.url
    }

    static let composeURL = URL(string: "https://x.com/compose/post")!
}

struct NavigationRequest: Equatable {
    var destination: Destination
    var url: URL?
    var token: Int
}
