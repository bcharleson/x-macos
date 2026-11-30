import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @AppStorage(LegacyInstall.menuBarKey) private var showMenuBar = true
    @AppStorage("x.useSiteSidebar") private var useSiteSidebar = false
    @AppStorage(LegacyInstall.hotkeyKey) private var hotkeyRaw = HotKeyPreset.commandShiftX.rawValue
    @State private var loginStatus = SMAppService.mainApp.status
    @State private var loginError: String?

    var body: some View {
        Form {
            Section("Window") {
                Toggle("Show in menu bar", isOn: $showMenuBar)
                Toggle("Show X’s own sidebar", isOn: $useSiteSidebar)
                Picker("Show this window", selection: $hotkeyRaw) {
                    ForEach(HotKeyPreset.allCases) { preset in
                        Text(preset.label).tag(preset.rawValue)
                    }
                }
                .onChange(of: hotkeyRaw) { _, value in
                    guard let preset = HotKeyPreset(rawValue: value) else { return }
                    HotKeyManager.shared.setPreset(preset)
                }
                Toggle("Open at login", isOn: loginBinding)
                if let loginError {
                    Text(loginError)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }
            Section("Updates") {
                LabeledContent("Version") {
                    Text("\(UpdateManager.shared.currentVersion) (\(UpdateManager.shared.currentBuild))")
                        .foregroundStyle(.secondary)
                }
                Button("Check for Updates…") {
                    UpdateManager.shared.checkForUpdates(nil)
                }
                Text("Installed copies of Grok for Mac update on this same channel and are replaced by this app.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Section("Grok") {
                Button("Open Grok on the web") {
                    AppModel.shared.openGrokWebsite()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 360)
        .padding(8)
    }

    private var loginBinding: Binding<Bool> {
        Binding(
            get: { loginStatus == .enabled },
            set: { enabled in
                do {
                    if enabled {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                    loginError = nil
                } catch {
                    loginError = error.localizedDescription
                }
                loginStatus = SMAppService.mainApp.status
            }
        )
    }
}
