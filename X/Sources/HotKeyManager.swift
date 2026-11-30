import Carbon
import Foundation

protocol HotKeyDelegate: AnyObject {
    func hotKeyTriggered()
}

enum HotKeyPreset: Int, CaseIterable, Identifiable {
    case optionSpace = 0
    case controlSpace = 1
    case commandShiftG = 2
    case optionG = 3
    case commandShiftX = 4

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .optionSpace: return "Option–Space"
        case .controlSpace: return "Control–Space"
        case .commandShiftG: return "Command–Shift–G"
        case .optionG: return "Option–G"
        case .commandShiftX: return "Command–Shift–X"
        }
    }

    var keyCode: UInt32 {
        switch self {
        case .optionSpace, .controlSpace: return 49
        case .commandShiftG, .optionG: return 5
        case .commandShiftX: return 7
        }
    }

    var modifiers: UInt32 {
        switch self {
        case .optionSpace, .optionG: return UInt32(optionKey)
        case .controlSpace: return UInt32(controlKey)
        case .commandShiftG: return UInt32(cmdKey | shiftKey)
        case .commandShiftX: return UInt32(cmdKey | shiftKey)
        }
    }

    /// Missing key means a fresh install. A stored value, including 0, is a Grok for Mac preference.
    static func stored(in defaults: UserDefaults = .standard) -> HotKeyPreset {
        guard defaults.object(forKey: LegacyInstall.hotkeyKey) != nil else { return .commandShiftX }
        return HotKeyPreset(rawValue: defaults.integer(forKey: LegacyInstall.hotkeyKey)) ?? .commandShiftX
    }
}

final class HotKeyManager {
    static let shared = HotKeyManager()
    weak var delegate: HotKeyDelegate?

    private var eventHandler: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    private let hotKeySignature = OSType(0x584D4143) // 'XMAC'

    func setup() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            HotKeyManager.shared.delegate?.hotKeyTriggered()
            return noErr
        }, 1, &eventType, nil, &eventHandler)
        setPreset(HotKeyPreset.stored())
    }

    func setPreset(_ preset: HotKeyPreset) {
        UserDefaults.standard.set(preset.rawValue, forKey: LegacyInstall.hotkeyKey)
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        let id = EventHotKeyID(signature: hotKeySignature, id: 1)
        RegisterEventHotKey(preset.keyCode, preset.modifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef)
    }
}
