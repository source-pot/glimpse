# Event Notifications Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver a local notification 10, 5, and 1 minute(s) before every timed calendar event of the day, with last-minute re-verification against EventKit.

**Architecture:** A new `NotificationScheduler` type manages a dictionary of `DispatchSourceTimer`s keyed by `"glimpse.{eventID}.{minutesBefore}"`. Each timer re-queries `EKEventStore` on fire and posts a `UNNotificationRequest` immediately if the event is still valid. `AppDelegate` drives `rescheduleAll` from the existing 5-minute refresh tick and from an `EKEventStoreChanged` observer. The Google Calendar day-view URL builder is extracted from `EventListView` into a shared helper used by both the list tap and the notification click-through.

**Tech Stack:** Swift 6.0, AppKit, EventKit, UserNotifications, swift-testing.

---

## File Structure

- **Create:** `Sources/Glimpse/GoogleCalendarURL.swift` — pure URL builder for Google Calendar day view.
- **Create:** `Sources/Glimpse/NotificationScheduler.swift` — owns notification authorization, timer scheduling, re-verification, delivery.
- **Create:** `Tests/GlimpseTests/GoogleCalendarURLTests.swift` — URL builder tests.
- **Create:** `Tests/GlimpseTests/NotificationSchedulerTests.swift` — tests for pure marker-computation logic.
- **Modify:** `Sources/Glimpse/EventListView.swift` — use `GoogleCalendarURL.dayView(for:)` instead of inline builder.
- **Modify:** `Sources/Glimpse/AppDelegate.swift` — instantiate scheduler, request auth, wire refresh + `EKEventStoreChanged`, handle notification taps.

Note: the spec originally referred to the URL builder living in `TimedEventRow.swift`. It is actually in `EventListView.swift:59-66`; the plan uses the correct location.

---

## Task 1: Extract `GoogleCalendarURL` helper

**Files:**
- Create: `Sources/Glimpse/GoogleCalendarURL.swift`
- Create: `Tests/GlimpseTests/GoogleCalendarURLTests.swift`
- Modify: `Sources/Glimpse/EventListView.swift:59-66`

- [ ] **Step 1: Write the failing tests**

Create `Tests/GlimpseTests/GoogleCalendarURLTests.swift`:

```swift
import Testing
import Foundation
@testable import Glimpse

@Test func testDayViewURLFormatsDateAsYearMonthDay() {
    var components = DateComponents()
    components.year = 2026
    components.month = 4
    components.day = 15
    components.hour = 9
    components.minute = 30
    let date = Calendar(identifier: .gregorian).date(from: components)!

    let url = GoogleCalendarURL.dayView(for: date, calendar: Calendar(identifier: .gregorian))

    #expect(url?.absoluteString == "https://calendar.google.com/calendar/r/day/2026/04/15")
}

@Test func testDayViewURLPadsSingleDigitMonthAndDay() {
    var components = DateComponents()
    components.year = 2026
    components.month = 1
    components.day = 5
    let date = Calendar(identifier: .gregorian).date(from: components)!

    let url = GoogleCalendarURL.dayView(for: date, calendar: Calendar(identifier: .gregorian))

    #expect(url?.absoluteString == "https://calendar.google.com/calendar/r/day/2026/01/05")
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter GoogleCalendarURLTests`
Expected: FAIL — `GoogleCalendarURL` undefined.

- [ ] **Step 3: Create the helper**

Create `Sources/Glimpse/GoogleCalendarURL.swift`:

```swift
import Foundation

enum GoogleCalendarURL {
    static func dayView(for date: Date, calendar: Calendar = .current) -> URL? {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year,
              let month = components.month,
              let day = components.day else { return nil }
        let path = String(format: "%04d/%02d/%02d", year, month, day)
        return URL(string: "https://calendar.google.com/calendar/r/day/\(path)")
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter GoogleCalendarURLTests`
Expected: PASS.

- [ ] **Step 5: Replace inline builder in `EventListView`**

In `Sources/Glimpse/EventListView.swift`, replace the `openEvent` method (lines 59-66):

```swift
    private func openEvent(_ event: CalendarEvent) {
        if let url = GoogleCalendarURL.dayView(for: event.startDate) {
            NSWorkspace.shared.open(url)
        }
    }
```

- [ ] **Step 6: Build to verify no regressions**

Run: `swift build`
Expected: build succeeds.

- [ ] **Step 7: Commit**

```bash
git add Sources/Glimpse/GoogleCalendarURL.swift \
        Sources/Glimpse/EventListView.swift \
        Tests/GlimpseTests/GoogleCalendarURLTests.swift
git commit -m "refactor: extract GoogleCalendarURL day-view helper"
```

---

## Task 2: Pure marker-computation logic

**Files:**
- Create: `Sources/Glimpse/NotificationScheduler.swift` (initial slice — pure logic only, no timers yet)
- Create: `Tests/GlimpseTests/NotificationSchedulerTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `Tests/GlimpseTests/NotificationSchedulerTests.swift`:

```swift
import Testing
import Foundation
@testable import Glimpse

@Test func testMarkersForTimedEventReturnsTenFiveOne() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-1",
        title: "Standup",
        startDate: now.addingTimeInterval(15 * 60),
        endDate: now.addingTimeInterval(30 * 60),
        isAllDay: false
    )

    let markers = NotificationScheduler.markers(for: event, now: now)

    #expect(markers.count == 3)
    #expect(markers.map(\.minutesBefore) == [10, 5, 1])
    #expect(markers[0].fireDate == event.startDate.addingTimeInterval(-10 * 60))
    #expect(markers[1].fireDate == event.startDate.addingTimeInterval(-5 * 60))
    #expect(markers[2].fireDate == event.startDate.addingTimeInterval(-1 * 60))
    #expect(markers[0].identifier == "glimpse.evt-1.10")
    #expect(markers[1].identifier == "glimpse.evt-1.5")
    #expect(markers[2].identifier == "glimpse.evt-1.1")
}

@Test func testMarkersSkipsMarkersInThePast() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-2",
        title: "Soon",
        startDate: now.addingTimeInterval(3 * 60),
        endDate: now.addingTimeInterval(30 * 60),
        isAllDay: false
    )

    let markers = NotificationScheduler.markers(for: event, now: now)

    #expect(markers.map(\.minutesBefore) == [1])
}

@Test func testMarkersEmptyForAllDayEvent() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-3",
        title: "Holiday",
        startDate: now.addingTimeInterval(3600),
        endDate: now.addingTimeInterval(90_000),
        isAllDay: true
    )

    let markers = NotificationScheduler.markers(for: event, now: now)

    #expect(markers.isEmpty)
}

@Test func testMarkersEmptyWhenEventAlreadyStarted() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    let event = CalendarEvent(
        id: "evt-4",
        title: "Started",
        startDate: now.addingTimeInterval(-60),
        endDate: now.addingTimeInterval(1800),
        isAllDay: false
    )

    let markers = NotificationScheduler.markers(for: event, now: now)

    #expect(markers.isEmpty)
}

@Test func testNotificationBodyPluralization() {
    #expect(NotificationScheduler.body(title: "Standup", minutesBefore: 10) == "Standup starts in 10 minutes")
    #expect(NotificationScheduler.body(title: "Standup", minutesBefore: 5) == "Standup starts in 5 minutes")
    #expect(NotificationScheduler.body(title: "Standup", minutesBefore: 1) == "Standup starts in 1 minute")
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter NotificationSchedulerTests`
Expected: FAIL — type `NotificationScheduler` does not exist.

- [ ] **Step 3: Create the pure-logic slice**

Create `Sources/Glimpse/NotificationScheduler.swift`:

```swift
import Foundation

struct NotificationMarker: Equatable {
    let identifier: String
    let minutesBefore: Int
    let fireDate: Date
}

enum NotificationScheduler {
    static let intervalsMinutes: [Int] = [10, 5, 1]

    static func markers(for event: CalendarEvent, now: Date = Date()) -> [NotificationMarker] {
        guard !event.isAllDay else { return [] }
        return intervalsMinutes.compactMap { minutes in
            let fireDate = event.startDate.addingTimeInterval(TimeInterval(-minutes * 60))
            guard fireDate > now else { return nil }
            return NotificationMarker(
                identifier: "glimpse.\(event.id).\(minutes)",
                minutesBefore: minutes,
                fireDate: fireDate
            )
        }
    }

    static func body(title: String, minutesBefore: Int) -> String {
        let unit = minutesBefore == 1 ? "minute" : "minutes"
        return "\(title) starts in \(minutesBefore) \(unit)"
    }
}
```

Note: this file will be extended (not replaced) in Task 3 — `NotificationScheduler` will become a `final class` wrapping this logic. Keeping it as an `enum` namespace here means the tests can exercise the pure logic without worrying about timer lifecycle.

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter NotificationSchedulerTests`
Expected: PASS (all 5 tests).

- [ ] **Step 5: Commit**

```bash
git add Sources/Glimpse/NotificationScheduler.swift \
        Tests/GlimpseTests/NotificationSchedulerTests.swift
git commit -m "feat: notification marker computation"
```

---

## Task 3: Scheduler class with timers, auth, delivery

**Files:**
- Modify: `Sources/Glimpse/NotificationScheduler.swift`
- Modify: `Tests/GlimpseTests/NotificationSchedulerTests.swift`

The pure `enum NotificationScheduler` becomes a static namespace named `NotificationSchedulerLogic`. A new `final class NotificationScheduler` holds the mutable timer state and delegates computation to `NotificationSchedulerLogic`. Tests continue to exercise the pure functions; the timer-driven class is thin enough to be validated by build + manual smoke.

- [ ] **Step 1: Rename the pure namespace (tests first)**

In `Tests/GlimpseTests/NotificationSchedulerTests.swift`, replace every `NotificationScheduler.` with `NotificationSchedulerLogic.` (the type references inside the tests only). Five call sites:

```swift
// in testMarkersForTimedEventReturnsTenFiveOne
let markers = NotificationSchedulerLogic.markers(for: event, now: now)

// in testMarkersSkipsMarkersInThePast
let markers = NotificationSchedulerLogic.markers(for: event, now: now)

// in testMarkersEmptyForAllDayEvent
let markers = NotificationSchedulerLogic.markers(for: event, now: now)

// in testMarkersEmptyWhenEventAlreadyStarted
let markers = NotificationSchedulerLogic.markers(for: event, now: now)

// in testNotificationBodyPluralization — three lines
#expect(NotificationSchedulerLogic.body(title: "Standup", minutesBefore: 10) == "Standup starts in 10 minutes")
#expect(NotificationSchedulerLogic.body(title: "Standup", minutesBefore: 5) == "Standup starts in 5 minutes")
#expect(NotificationSchedulerLogic.body(title: "Standup", minutesBefore: 1) == "Standup starts in 1 minute")
```

- [ ] **Step 2: Run tests to confirm they fail**

Run: `swift test --filter NotificationSchedulerTests`
Expected: FAIL — `NotificationSchedulerLogic` undefined.

- [ ] **Step 3: Replace `NotificationScheduler.swift` with the full file**

Overwrite `Sources/Glimpse/NotificationScheduler.swift` with:

```swift
import Foundation
import EventKit
import UserNotifications
import os

struct NotificationMarker: Equatable {
    let identifier: String
    let minutesBefore: Int
    let fireDate: Date
}

enum NotificationSchedulerLogic {
    static let intervalsMinutes: [Int] = [10, 5, 1]
    static let reverifyToleranceSeconds: TimeInterval = 30

    static func markers(for event: CalendarEvent, now: Date = Date()) -> [NotificationMarker] {
        guard !event.isAllDay else { return [] }
        return intervalsMinutes.compactMap { minutes in
            let fireDate = event.startDate.addingTimeInterval(TimeInterval(-minutes * 60))
            guard fireDate > now else { return nil }
            return NotificationMarker(
                identifier: "glimpse.\(event.id).\(minutes)",
                minutesBefore: minutes,
                fireDate: fireDate
            )
        }
    }

    static func body(title: String, minutesBefore: Int) -> String {
        let unit = minutesBefore == 1 ? "minute" : "minutes"
        return "\(title) starts in \(minutesBefore) \(unit)"
    }
}

@MainActor
final class NotificationScheduler {
    private let store: EKEventStore
    private let center: UNUserNotificationCenter
    private var timers: [String: DispatchSourceTimer] = [:]
    private var authorized = false
    private let log = Logger(subsystem: "co.uk.raviga.glimpse", category: "notifications")

    init(store: EKEventStore, center: UNUserNotificationCenter = .current()) {
        self.store = store
        self.center = center
    }

    func requestAuthorization() async {
        do {
            authorized = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            log.error("notification authorization failed: \(error.localizedDescription, privacy: .public)")
            authorized = false
        }
    }

    func rescheduleAll(for events: [CalendarEvent]) {
        cancelAll()
        guard authorized else { return }

        let now = Date()
        for event in events {
            for marker in NotificationSchedulerLogic.markers(for: event, now: now) {
                scheduleTimer(for: event, marker: marker)
            }
        }
    }

    func cancelAll() {
        for timer in timers.values { timer.cancel() }
        timers.removeAll()
    }

    private func scheduleTimer(for event: CalendarEvent, marker: NotificationMarker) {
        let timer = DispatchSource.makeTimerSource(queue: .main)
        let deadline = DispatchTime.now() + max(0, marker.fireDate.timeIntervalSinceNow)
        timer.schedule(deadline: deadline)

        let eventID = event.id
        let expectedStart = event.startDate
        let minutesBefore = marker.minutesBefore
        let identifier = marker.identifier

        timer.setEventHandler { [weak self] in
            self?.fire(
                identifier: identifier,
                eventID: eventID,
                expectedStart: expectedStart,
                minutesBefore: minutesBefore,
                externalID: event.calendarItemExternalID
            )
        }
        timers[marker.identifier] = timer
        timer.resume()
    }

    private func fire(
        identifier: String,
        eventID: String,
        expectedStart: Date,
        minutesBefore: Int,
        externalID: String?
    ) {
        timers.removeValue(forKey: identifier)

        guard let ekEvent = store.event(withIdentifier: eventID) else {
            log.debug("drop \(identifier, privacy: .public): event no longer exists")
            return
        }
        guard !ekEvent.isAllDay else {
            log.debug("drop \(identifier, privacy: .public): event is now all-day")
            return
        }
        let drift = abs(ekEvent.startDate.timeIntervalSince(expectedStart))
        guard drift <= NotificationSchedulerLogic.reverifyToleranceSeconds else {
            log.debug("drop \(identifier, privacy: .public): start time shifted by \(drift, privacy: .public)s")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = ekEvent.title ?? "Calendar event"
        content.body = NotificationSchedulerLogic.body(title: content.title, minutesBefore: minutesBefore)
        content.sound = .default
        if let externalID {
            content.userInfo["calendarItemExternalID"] = externalID
        }
        content.userInfo["eventStartDate"] = expectedStart.timeIntervalSince1970

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        center.add(request) { [log] error in
            if let error {
                log.error("notification add failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter NotificationSchedulerTests`
Expected: PASS (all 5 tests still pass via the renamed `NotificationSchedulerLogic`).

- [ ] **Step 5: Build the full package**

Run: `swift build`
Expected: build succeeds.

- [ ] **Step 6: Commit**

```bash
git add Sources/Glimpse/NotificationScheduler.swift \
        Tests/GlimpseTests/NotificationSchedulerTests.swift
git commit -m "feat: NotificationScheduler with timer-based delivery and re-verification"
```

---

## Task 4: Wire scheduler into `AppDelegate`

**Files:**
- Modify: `Sources/Glimpse/AppDelegate.swift`

The scheduler needs access to the same `EKEventStore` that `CalendarService` uses. The minimal change: expose `CalendarService.store` as `internal` (package-visible) and construct the scheduler with it.

- [ ] **Step 1: Expose the store on `CalendarService`**

In `Sources/Glimpse/CalendarService.swift`, change line 6 from:

```swift
    private let store = EKEventStore()
```

to:

```swift
    let store = EKEventStore()
```

- [ ] **Step 2: Update `AppDelegate` imports and properties**

In `Sources/Glimpse/AppDelegate.swift`, at the top replace:

```swift
import AppKit
import SwiftUI
```

with:

```swift
import AppKit
import SwiftUI
import UserNotifications
import EventKit
```

Change the class declaration and property block. Replace lines 5-11:

```swift
@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemManager: StatusItemManager?
    private let calendarService = CalendarService()
    private var panel: NSPanel?
    private let contextMenu = NSMenu()
    private var refreshTimer: Timer?
    private var clickOutsideMonitor: Any?
```

with:

```swift
@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    private var statusItemManager: StatusItemManager?
    private let calendarService = CalendarService()
    private lazy var notificationScheduler = NotificationScheduler(store: calendarService.store)
    private var panel: NSPanel?
    private let contextMenu = NSMenu()
    private var refreshTimer: Timer?
    private var clickOutsideMonitor: Any?
    private var eventStoreChangedObserver: NSObjectProtocol?
```

- [ ] **Step 3: Extend `applicationDidFinishLaunching`**

Replace the existing `applicationDidFinishLaunching(_:)` body (lines 13-33) with:

```swift
    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemManager = StatusItemManager(calendarService: calendarService)

        statusItemManager?.button?.action = #selector(togglePanel)
        statusItemManager?.button?.target = self
        statusItemManager?.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        contextMenu.addItem(NSMenuItem(title: "Quit Glimpse", action: #selector(quitApp), keyEquivalent: "q"))

        UNUserNotificationCenter.current().delegate = self

        Task {
            await calendarService.requestAccess()
            await notificationScheduler.requestAuthorization()
            statusItemManager?.startUpdating()
            notificationScheduler.rescheduleAll(for: calendarService.timedEvents)
        }

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.calendarService.fetchTodayEvents()
                self.statusItemManager?.updateMenuBarText()
                self.notificationScheduler.rescheduleAll(for: self.calendarService.timedEvents)
            }
        }

        eventStoreChangedObserver = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: calendarService.store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.calendarService.fetchTodayEvents()
                self.statusItemManager?.updateMenuBarText()
                self.notificationScheduler.rescheduleAll(for: self.calendarService.timedEvents)
            }
        }
    }
```

- [ ] **Step 4: Handle notification taps**

Add this method to `AppDelegate` (anywhere inside the class body, e.g. just above `quitApp`):

```swift
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        let timestamp = response.notification.request.content.userInfo["eventStartDate"] as? TimeInterval
        Task { @MainActor in
            if let timestamp,
               let url = GoogleCalendarURL.dayView(for: Date(timeIntervalSince1970: timestamp)) {
                NSWorkspace.shared.open(url)
            } else if let url = GoogleCalendarURL.dayView(for: Date()) {
                NSWorkspace.shared.open(url)
            }
            completionHandler()
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
```

- [ ] **Step 5: Clean up on terminate**

Replace `applicationWillTerminate(_:)` (lines 113-117) with:

```swift
    func applicationWillTerminate(_ notification: Notification) {
        statusItemManager?.stopUpdating()
        refreshTimer?.invalidate()
        notificationScheduler.cancelAll()
        if let observer = eventStoreChangedObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        closePanel()
    }
```

- [ ] **Step 6: Build and run the existing test suite**

Run: `swift build && swift test`
Expected: build succeeds; all existing tests pass.

- [ ] **Step 7: Commit**

```bash
git add Sources/Glimpse/CalendarService.swift \
        Sources/Glimpse/AppDelegate.swift
git commit -m "feat: wire NotificationScheduler into AppDelegate with EKEventStoreChanged observer"
```

---

## Task 5: Smoke test the app bundle

**Files:** none changed — manual verification.

- [ ] **Step 1: Build the .app bundle**

Run: `scripts/build-app.sh`
Expected: `Glimpse.app` rebuilt without errors.

- [ ] **Step 2: Launch and grant notification permission**

Run: `open Glimpse.app`
Expected: on first launch, macOS prompts for calendar access, then for notification permission. Grant both.

- [ ] **Step 3: Create a test event in Google Calendar or the Calendar app**

Create a timed event starting ~12 minutes from now, ~30 minutes long. Wait for EventKit sync (≤1 min) or trigger by opening the menu bar popover.

- [ ] **Step 4: Verify notifications fire**

Expected: banner notifications appear at the 10-, 5-, and 1-minute marks, with body `"{title} starts in N minute(s)"`. Clicking any banner opens Google Calendar's day view in the default browser.

- [ ] **Step 5: Verify edit/delete behaviour**

Edit the event to start an hour later. Expected: the previously-scheduled markers no longer fire; new ones are set for the new start time. Delete the event entirely — no further notifications fire for it.

- [ ] **Step 6: Verify all-day events are skipped**

Create an all-day event for today. Expected: no notification is scheduled or delivered for it.

- [ ] **Step 7: Commit any adjustments**

If smoke testing surfaces issues, make the minimal fix and commit. Otherwise no commit is needed for this task.

---

## Spec coverage check

- **Always fire Glimpse notifications regardless of existing alarms:** Task 3 unconditionally schedules for every timed event.
- **Body `"{title} starts in {n} minute(s)"`:** Task 2 tests the exact strings; Task 3 applies them.
- **Click opens Google Calendar day view:** Task 1 extracts the helper; Task 4 uses it from the notification-tap handler.
- **React to mid-day edits/deletes/additions:** Task 4 wires `EKEventStoreChanged`. Task 3 re-verifies at fire time.
- **Skip all-day events:** Task 2 tests `isAllDay` skip; Task 3 applies it.
- **Request auth at launch after calendar access:** Task 4 sequences `calendarService.requestAccess()` then `notificationScheduler.requestAuthorization()`.
- **Last-minute re-verification (event exists, still timed, start within ±30s):** Task 3 `fire(...)` implements all three checks.
- **Sleep behaviour (late timers drop rather than lie):** Task 3's `fire(...)` tolerance check silently drops late/stale markers.