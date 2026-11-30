import Cocoa
import Sparkle

/// Sparkle client for the existing Grok for Mac feed.
///
/// Release builds check https://www.topoffunnel.com/downloads/appcast.xml.
/// The public key must stay `a+vXV7cwhCxuoSLMpuoX8e1G8O223alkm0FX+QxYHlk=`
/// or every installed copy will reject the update. Debug builds do not poll.
final class UpdateManager: NSObject {
    static let shared = UpdateManager()

    private var updaterController: SPUStandardUpdaterController!
    private let isConfiguredForUpdates: Bool
    private(set) var isUpdaterRunning = false

    var updater: SPUUpdater { updaterController.updater }

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0"
    }

    var currentBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "61"
    }

    private override init() {
        let feed = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String ?? ""
        let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? ""
        isConfiguredForUpdates = feed.hasPrefix("https://") && key.count >= 32
        super.init()

        #if DEBUG
        let shouldStart = false
        #else
        let shouldStart = isConfiguredForUpdates
        #endif

        updaterController = SPUStandardUpdaterController(
            startingUpdater: shouldStart,
            updaterDelegate: self,
            userDriverDelegate: nil
        )
        isUpdaterRunning = shouldStart
    }

    @objc func checkForUpdates(_ sender: Any?) {
        guard isConfiguredForUpdates else { return }
        if !isUpdaterRunning {
            do {
                try updaterController.updater.start()
                isUpdaterRunning = true
            } catch {
                return
            }
        }
        updaterController.checkForUpdates(sender)
    }
}

extension UpdateManager: SPUUpdaterDelegate {}
