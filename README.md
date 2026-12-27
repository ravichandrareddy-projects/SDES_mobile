# SDES Mobile

SDES runs one-time focus schedules and keeps the last 30 session reports on this device. The timer uses the saved start and end timestamps. If you create a session already in progress, scoring starts when you save it. Choose a date in the editor. If both times have passed on that date, the editor asks for a later day or time. An earlier end time means the next day.

## Home and reminders

- Swipe the week or tap the date to browse plans. Tap a day and use **Add session** to schedule it. Fire marks 94–100% completion, green 50–93%, yellow less than half, a faded circle zero, and a dash a rest day.
- Tap the numbers to see daily progress. Focused time and day score use sessions ending on the selected date. The score divides their combined focused time by their combined planned time. The streak counts fire days, skipping days without a plan. A scheduled day below 94% resets the streak at midnight. Unfinished sessions count toward the day's planned time.
- Daily totals are stored separately from the last 30 reports. Upgrading imports the reports still available on this device.
- Save a focus session more than five minutes in advance to receive its reminder. The preview includes the title and start time. It does not turn on blocking. Android may defer reminders during deep sleep. The start and end alarms are scheduled separately from the preview.

## Ego Coins

Tap the coin balance on Home or open More → Ego Coins. A closed local day with a score of 94–100% earns 3 coins, 50–93% earns 2, and lower scores or rest days earn none. Today's projection updates as the plan changes. The balance uses saved daily history, including earlier dates, less permanent unlocks. Purchases are local to this installation and equipping an owned item is free. The Aurora theme works across mobile platforms. Android also offers Star trail, Solar crown and Rift strike for the custom shield.

The gold coin uses the SDES app logo. On Home, the flame moves on qualifying days and on the active streak. Reduced motion keeps it still.

## Test Astra in 3D

Open **More → Settings & Profile → Testing**. Press Play for a three-hit crescent strike. Drag the scene to rotate the camera, scrub the timeline to inspect a pose, or tap **1×** for half speed. The preview runs locally and needs WebGL in the system WebView. It leaves the equipped guardian, focus timer and purchases unchanged.

## Focus controls

- **Start now** moves an upcoming session to the present. It keeps its original duration and cancels the previous start. Starting during an active window keeps the original end.
- **Pause** and **Break** release session restrictions. Resume keeps the scheduled end time. **Stop** ends all currently overlapping focus sessions so another active schedule cannot immediately reapply the shield. Later sessions remain scheduled.
- **App Shield** supplies the default selection. A session-specific selection overrides that default. On Android, a closed padlock means an explicit always-on rule, independent of timers. In strict mode checked apps are blocked and unchecked apps are exceptions. Home, phone controls, Android settings and SDES are exempt.
- **View reports** shows the session status, focused time, and a score from 0 to 100. The score is the percentage of planned time the timer was active, rounded down. Breaks and time after an early stop earn no credit. The score measures the timer only. Android also counts shield appearances. Enable **Read scores aloud in SDES** in Settings for foreground announcements.

## Android

Open **More → Ego**, choose **Reaper 3D**, **Astra 3D**, Reaper 2D, Kitsune, Volt or Nova, then tap **Save**. Turn on **Animate on block** for the attack. The live shield uses the blocked app’s icon. When the pieces separate, the active schedule name becomes the headline. Turn motion off for a still image and immediate schedule title. Tap the artwork to replay. Reaper 3D uses a two-handed scythe. Astra 3D uses a crescent polearm. Both run locally with WebGL and fall back to Reaper 2D when 3D is unavailable. Saving a new guardian is optional. Existing selections survive the update.

On the shield, **Go to Home** and Android Back return to the phone launcher. In SDES, Back unwinds open pages and previously visited tabs until Home, where it leaves the app. Tapping Home directly clears tab history. Leaving the app keeps the timer running.

 **More → Status bar color** selects the tint above the main tabs.

Use Flutter 3.50.4, Android SDK 36 and a compatible JDK. Run `flutter pub get`, `flutter test`, then `flutter build apk --release`. The repository uses the local debug signing key for sideload testing. Set up release signing before store distribution. The native unit tests run with `./gradlew :app:testDebugUnitTest` inside android after Flutter initializes the wrapper.

Grant Usage Access and Display over other apps. Allow notifications and Alarms & reminders for scheduled starts. When exact alarms are disabled Android can delay delivery. Force-stopping SDES in system settings prevents background work until reopened.

## iOS

Use a Mac with Xcode, CocoaPods and Flutter 3.50.4. Run `flutter pub get` then `flutter build ios --release --no-codesign` to check compilation. The manual GitHub Actions workflow also checks that FocusMonitor.appex is embedded.

For a device build, open ios/Runner.xcworkspace. Configure the same Apple team on Runner and FocusMonitor, with unique bundle identifiers, Family Controls, and the shared App Group in Focus.entitlements and Runner/FocusPlan.swift. The supplied group is group.com.sdes.focus.sdesCompanion. Archive with the appropriate provisioning profiles. Distribution requires [Apple approval for Family Controls](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement) for the app and monitor.

iOS 16+ uses Apple's private picker and Screen Time shield. It does not use the Android overlay, expose Android-style per-launch counts or enumerate installed packages. [Device Activity monitoring requires at least 15 minutes](https://developer.apple.com/documentation/deviceactivity/deviceactivitycenter/monitoringerror/intervaltooshort). Choose apps in Screen Time setup before scheduling.

## Device checks

1. Choose one distracting app and leave another unchecked. Schedule a start a few minutes ahead and lock the phone. Confirm a start notification, selected-only blocking, and access to the launcher.
2. Stop early and reopen both apps. Confirm immediate release and a stopped report. Close and reopen SDES while the original time window is still active. The stopped session should stay stopped.
3. Let a second session expire in the background with the shield showing. Confirm that it disappears, a completion alert appears, and the report survives relaunch.
4. Repeat after editing and deleting an upcoming session, pausing and resuming, setting an always-on rule on Android, and scheduling across midnight.
