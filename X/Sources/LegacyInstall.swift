import Foundation

/// Detects an in-place Sparkle upgrade from Grok for Mac.
///
/// The new app keeps the bundle id `com.xai.Grok`, so it inherits that app's
/// UserDefaults. These keys were written by Grok for Mac and are not written
/// by X for Mac before the welcome check runs.
enum LegacyInstall {
    static let markerKeys = ["safetyEnabled", "selected_model", "chatRetention"]
    static let migrationShownKey = "x.didShowMigration"
    static let menuBarKey = "showMenuBarIcon"
    static let hotkeyKey = "hotkeyPreset"

    static func shouldOfferMigration(hasLegacyMarker: Bool, migrationAlreadyShown: Bool) -> Bool {
        hasLegacyMarker && !migrationAlreadyShown
    }

    static func hasLegacyMarker(in defaults: UserDefaults) -> Bool {
        markerKeys.contains { defaults.object(forKey: $0) != nil }
    }
}
