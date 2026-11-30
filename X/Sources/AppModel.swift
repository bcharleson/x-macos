import AppKit
import Foundation

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var destination: Destination = .home
    @Published var request: NavigationRequest
    @Published var showMigration: Bool
    @Published var moneyNeedsSafari = false

    private var token = 0

    private init() {
        request = NavigationRequest(destination: .home, url: Destination.home.url, token: 0)
        let defaults = UserDefaults.standard
        showMigration = LegacyInstall.shouldOfferMigration(
            hasLegacyMarker: LegacyInstall.hasLegacyMarker(in: defaults),
            migrationAlreadyShown: defaults.bool(forKey: LegacyInstall.migrationShownKey)
        )
    }

    func open(_ destination: Destination) {
        self.destination = destination
        token += 1
        request = NavigationRequest(destination: destination, url: destination.url, token: token)
    }

    func search(_ query: String) {
        guard let url = Destination.searchURL(query: query) else { return }
        destination = .search
        token += 1
        request = NavigationRequest(destination: .search, url: url, token: token)
    }

    func compose() {
        token += 1
        request = NavigationRequest(destination: destination, url: Destination.composeURL, token: token)
    }

    func dismissMigration() {
        UserDefaults.standard.set(true, forKey: LegacyInstall.migrationShownKey)
        showMigration = false
    }

    func continueMoneyInSafari() {
        XMoneyPasskeyHandoffController.shared.start { [weak self] in
            self?.moneyNeedsSafari = false
            self?.open(.money)
        }
    }

    func openGrokWebsite() {
        if let url = URL(string: "https://grok.com") {
            NSWorkspace.shared.open(url)
        }
    }
}
