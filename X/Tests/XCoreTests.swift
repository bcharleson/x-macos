import XCTest

final class DestinationTests: XCTestCase {
    func testHomeOpensTheFollowingTimeline() {
        XCTAssertEqual(Destination.home.url?.absoluteString, "https://x.com/home")
    }

    func testProfileHasNoStableURL() {
        XCTAssertNil(Destination.profile.url)
    }

    func testSearchEncodesTheQuery() {
        let url = Destination.searchURL(query: "swift mac")
        XCTAssertEqual(url?.absoluteString, "https://x.com/search?q=swift%20mac&src=typed_query")
    }

    func testBlankSearchIsIgnored() {
        XCTAssertNil(Destination.searchURL(query: "   "))
    }
}

final class LinkPolicyTests: XCTestCase {
    func testXStaysInTheApp() {
        let url = URL(string: "https://x.com/home")!
        let decision = LinkPolicy.decision(url: url, isMainFrame: true, kind: .linkActivated)
        XCTAssertEqual(decision, .loadInApp)
    }

    func testExternalClickLeavesTheApp() {
        let url = URL(string: "https://example.com/story")!
        let decision = LinkPolicy.decision(url: url, isMainFrame: true, kind: .linkActivated)
        XCTAssertEqual(decision, .openExternally)
    }

    func testLoginRedirectStaysInTheApp() {
        let url = URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        let decision = LinkPolicy.decision(url: url, isMainFrame: true, kind: .other)
        XCTAssertEqual(decision, .loadInApp)
    }

    func testLookalikeHostIsExternal() {
        XCTAssertFalse(LinkPolicy.isAllowed(URL(string: "https://notx.com/home")!))
    }
}

final class LegacyInstallTests: XCTestCase {
    func testUpgradeFromGrokShowsTheWelcome() {
        XCTAssertTrue(LegacyInstall.shouldOfferMigration(hasLegacyMarker: true, migrationAlreadyShown: false))
    }

    func testFreshInstallSkipsTheWelcome() {
        XCTAssertFalse(LegacyInstall.shouldOfferMigration(hasLegacyMarker: false, migrationAlreadyShown: false))
    }

    func testWelcomeShowsOnce() {
        XCTAssertFalse(LegacyInstall.shouldOfferMigration(hasLegacyMarker: true, migrationAlreadyShown: true))
    }
}

final class MoneyURLTests: XCTestCase {
    func testMoneyPathIsDetected() {
        XCTAssertTrue(XMoneyPasskeyHandoff.isMoneyURL(URL(string: "https://x.com/i/money")!))
    }

    func testHomeIsNotMoney() {
        XCTAssertFalse(XMoneyPasskeyHandoff.isMoneyURL(URL(string: "https://x.com/home")!))
    }

    func testMoneySubdomainIsDetected() {
        XCTAssertTrue(XMoneyPasskeyHandoff.isMoneyURL(URL(string: "https://money.x.com/verify")!))
    }
}
