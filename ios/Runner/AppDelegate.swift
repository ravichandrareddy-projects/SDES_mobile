import DeviceActivity
import FamilyControls
import Flutter
import SwiftUI
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    override func application(_ application: UIApplication,
        didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return super.application(application, didFinishLaunchingWithOptions: options)
    }

    func didInitializeImplicitFlutterEngine(_ bridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: bridge.pluginRegistry)
        guard let registrar = bridge.pluginRegistry.registrar(forPlugin: "SDESFocus") else { return }
        for suffix in ["permissions", "blocker"] {
            let channel = FlutterMethodChannel(name: "com.sdes.focus/" + suffix,
                                               binaryMessenger: registrar.messenger())
            channel.setMethodCallHandler { [weak self] call, result in
                self?.handleFocus(call, result)
            }
        }
    }

    private func handleFocus(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        switch call.method {
        case "chooseApps":
            let args = call.arguments as? [String: Any]
            Task { @MainActor in
                do {
                    try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                    guard let host = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                        .first(where: { $0.activationState == .foregroundActive })?.keyWindow?.rootViewController
                    else { throw CocoaError(.userCancelled) }
                    let initial = args?["selection"] as? String ?? FocusPlan.defaults.string(forKey: "selection")
                    let picker = SelectionSheet(selection: FocusPlan.selection(initial)) { selection in
                        host.dismiss(animated: true)
                        guard let selection, let data = try? JSONEncoder().encode(selection) else {
                            result(nil)
                            return
                        }
                        let encoded = data.base64EncodedString()
                        if args?["saveDefault"] as? Bool == true {
                            FocusPlan.defaults.set(encoded, forKey: "selection")
                            FocusPlan.reconcile()
                        }
                        result(encoded)
                    }
                    let controller = UIHostingController(rootView: picker)
                    controller.isModalInPresentation = true
                    host.present(controller, animated: true)
                } catch {
                    result(FlutterError(code: "screen_time", message: error.localizedDescription, details: nil))
                }
            }
        case "replacePlan":
            guard let raw = call.arguments as? String,
                  let plan = try? JSONDecoder().decode(FocusPlan.self, from: Data(raw.utf8)) else {
                result(FlutterError(code: "plan", message: "Invalid focus schedule", details: nil))
                return
            }
            result(install(plan))
        case "checkNotificationAccess":
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                DispatchQueue.main.async { result(settings.authorizationStatus == .authorized) }
            }
        case "openNotificationAccess", "openAppSettings":
            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            result(nil)
        case "checkUsageAccess", "checkOverlay":
            result(AuthorizationCenter.shared.authorizationStatus == .approved)
        case "checkExactAlarm", "checkBatteryOptimization": result(true)
        case "checkDeviceAdmin": result(false)
        default: result(FlutterMethodNotImplemented)
        }
    }

    private func install(_ plan: FocusPlan) -> String? {
        let center = DeviceActivityCenter()
        let notifications = UNUserNotificationCenter.current()
        let defaults = FocusPlan.defaults
        let old = defaults.stringArray(forKey: "alerts") ?? []
        let now = Date()
        let future = plan.windows.filter { $0.starts > now }
        let outcomes = plan.reports ?? []
        let previews = future.filter { $0.starts.timeIntervalSince(now) > 300 }
        let previewIds = previews.map { "preview." + $0.name.rawValue }
        let ids = future.map { $0.name.rawValue } + outcomes.filter {
            Date(timeIntervalSince1970: Double($0.end) / 1000) > now
        }.map { "end." + $0.key }
        notifications.removePendingNotificationRequests(withIdentifiers: old)
        let activePreviews = Set(future.map { "preview." + $0.name.rawValue })
        notifications.removeDeliveredNotifications(withIdentifiers: old.filter {
            $0.hasPrefix("preview.") && !activePreviews.contains($0)
        })
        defaults.set(ids + Array(activePreviews), forKey: "alerts")
        let fields: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        func components(_ date: Date) -> DateComponents {
            Calendar.current.dateComponents(fields, from: date)
        }
        for window in future {
            let content = UNMutableNotificationContent()
            content.title = "Focus started"
            content.body = window.title
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: components(window.starts), repeats: false)
            notifications.add(UNNotificationRequest(identifier: window.name.rawValue, content: content, trigger: trigger))
        }

        for (window, identifier) in zip(previews, previewIds) {
            let content = UNMutableNotificationContent()
            content.title = "Focus starts in 5 minutes"
            content.body = window.title + " · " + window.starts.formatted(date: .omitted, time: .shortened)
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components(window.starts.addingTimeInterval(-300)), repeats: false)
            notifications.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        }

        for report in outcomes {
            let end = Date(timeIntervalSince1970: Double(report.end) / 1000)
            guard end > now || (report.stopped && now.timeIntervalSince(end) < 5 &&
                defaults.string(forKey: "lastStop") != report.key) else { continue }
            let content = UNMutableNotificationContent()
            content.title = report.stopped ? "Timer stopped" : "Session complete"
            content.body = report.title + " · " + String(report.score) + "/100"
            content.sound = .default
            let trigger = end > now ? UNCalendarNotificationTrigger(dateMatching: components(end), repeats: false) : nil
            if report.stopped { defaults.set(report.key, forKey: "lastStop") }
            notifications.add(UNNotificationRequest(identifier: "end." + report.key, content: content, trigger: trigger))
        }
        let previous = FocusPlan.saved.windows
        let names = Set(center.activities)
        var armed: [FocusWindow] = []
        var warning: String?
        for window in plan.windows where window.ends > now {
            guard AuthorizationCenter.shared.authorizationStatus == .approved else {
                warning = "Allow Screen Time to block apps."
                break
            }
            guard window.end - window.start >= 900000 else {
                warning = "Timers under 15 minutes run without Screen Time blocking."
                continue
            }
            if names.contains(window.name) && previous.contains(where: {
                $0.id == window.id && $0.start == window.start && $0.end == window.end
            }) {
                armed.append(window)
                continue
            }
            do {
                let schedule = DeviceActivitySchedule(intervalStart: components(window.starts),
                    intervalEnd: components(window.ends), repeats: false)
                try center.startMonitoring(window.name, during: schedule)
                armed.append(window)
            } catch {
                warning = "Screen Time could not schedule " + window.title + ". " + error.localizedDescription
            }
        }
        defaults.set(try? JSONEncoder().encode(FocusPlan(windows: armed)), forKey: "armed")
        FocusPlan.reconcile()
        let keep = Set(armed.map { $0.name })
        let obsolete = names.filter { !keep.contains($0) }
        if !obsolete.isEmpty { center.stopMonitoring(Array(obsolete)) }
        return warning
    }
}

private struct SelectionSheet: View {
    @State var selection: FamilyActivitySelection
    let finish: (FamilyActivitySelection?) -> Void

    var body: some View {
        NavigationStack {
            FamilyActivityPicker(selection: $selection)
                .navigationTitle("Apps to block")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { finish(nil) } }
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { finish(selection) } }
                }
        }
    }
}
