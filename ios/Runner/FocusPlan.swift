import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

struct FocusWindow: Codable {
    let id: String
    let title: String
    let start: Int64
    let end: Int64
    let selection: String?

    var starts: Date { Date(timeIntervalSince1970: Double(start) / 1000) }
    var ends: Date { Date(timeIntervalSince1970: Double(end) / 1000) }
    var name: DeviceActivityName { DeviceActivityName("focus." + id) }
    var apps: FamilyActivitySelection {
        FocusPlan.selection(selection ?? FocusPlan.defaults.string(forKey: "selection"))
    }
}

struct SessionResult: Codable {
    let key: String
    let title: String
    let end: Int64
    let stopped: Bool
    let score: Int
}

struct FocusPlan: Codable {
    var reports: [SessionResult]? = nil
    let windows: [FocusWindow]
    static let defaults = UserDefaults(suiteName: "group.com.sdes.focus.sdesCompanion")!
    static let store = ManagedSettingsStore(named: .init("sdes"))
    static var saved: FocusPlan {
        guard let data = defaults.data(forKey: "armed"),
              let plan = try? JSONDecoder().decode(Self.self, from: data) else {
            return FocusPlan(windows: [])
        }
        return plan
    }

    static func selection(_ text: String?) -> FamilyActivitySelection {
        guard let text, let data = Data(base64Encoded: text),
              let value = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return FamilyActivitySelection() }
        return value
    }

    // Both the app and the monitor consult the newest plan, even for a delayed callback.
    static func reconcile() {
        let now = Date()
        guard let window = saved.windows.last(where: { $0.starts <= now && now < $0.ends }) else {
            store.clearAllSettings()
            return
        }
        let apps = window.apps
        store.shield.applications = apps.applicationTokens.isEmpty ? nil : apps.applicationTokens
        store.shield.applicationCategories = apps.categoryTokens.isEmpty ? nil : .specific(apps.categoryTokens)
        store.shield.webDomains = apps.webDomainTokens.isEmpty ? nil : apps.webDomainTokens
        store.shield.webDomainCategories = apps.categoryTokens.isEmpty ? nil : .specific(apps.categoryTokens)
    }
}
